#!/usr/bin/env bash
# Prepare Nix on a Muse VM and apply homeConfigurations.muse.
#
# Only the home directory survives a VM replacement, so the store lives in
# ~/nix and /nix is a symlink to it. Run this again whenever nix is missing: it
# restores the links and applies the configuration. It can also be run again
# after a failure and continues from what it already fetched.
#
# The approach comes from https://github.com/ncaq/dotfiles. See
# docs/systems/Muse.md.
set -euo pipefail

# Any Nix that can evaluate bootstrap.nix will do; it only fetches the patched
# one. The hash is the published .sha256 of the tarball.
nix_version=2.35.6
nix_sha256=b12ab64a291e41846b9da37b7f56eafa7683deaa267bafb2ed43440ab2f45f13
tarball=nix-$nix_version-x86_64-linux

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
repository=$(cd "$here/../.." && pwd -P)
nix_root=$HOME/nix
profile_bin=$HOME/.nix-profile/bin
# GC root of the patched Nix until the profile contains it.
bootstrap_nix=/nix/var/nix/gcroots/muse-bootstrap-nix
link_dir=/usr/local/bin
work=/var/tmp/muse-nix-bootstrap-$nix_version

die() {
  echo "install.sh: $*" >&2
  exit 1
}

# Runs inside bubblewrap, where /nix is the official Nix on a tmpfs.
bootstrap_inside() {
  local official='' candidate patched
  for candidate in /nix/store/*-nix-"$nix_version"; do
    [[ -x $candidate/bin/nix ]] && official=$candidate
  done
  [[ -n $official ]] || die "the official tarball has no nix executable"

  if [[ ! -e /nix/var/nix/muse-db-loaded ]]; then
    "$official/bin/nix-store" --load-db <"$work/reginfo"
    touch /nix/var/nix/muse-db-loaded
  fi

  # --max-jobs 0: compiling Nix would exhaust the tmpfs, so only substitute it.
  patched=$("$official/bin/nix" build --max-jobs 0 --no-link --print-out-paths \
    --file "$here/bootstrap.nix" out) ||
    die "cannot fetch the patched Nix; has CI built home-muse for this commit?"

  # Signatures were checked when the paths came from the cache.
  "$patched/bin/nix" copy --no-check-sigs --to "local?root=$HOME" "$patched"

  # Created last: this link also marks the bootstrap as finished.
  mkdir -p "$HOME${bootstrap_nix%/*}"
  ln -sfn "$patched" "$HOME$bootstrap_nix"
}

remove_work() {
  # Store directories are read-only.
  chmod -R u+w "$work"
  rm -rf "$work"
}

# The unpatched Nix cannot add paths below the home directory, where the
# runtime tags files with extended attributes. It can on a tmpfs, so run it
# there, with the directory bound to /nix.
bootstrap() {
  local command
  for command in bwrap curl tar xz sha256sum; do
    command -v "$command" >/dev/null || die "$command is required"
  done

  # /var/tmp is world-writable and we execute what is in here.
  if [[ -e $work || -L $work ]]; then
    [[ ! -L $work && -d $work && -O $work && $(stat -c %a "$work") == 700 ]] ||
      die "$work is not a private directory of ours; inspect and remove it"
  else
    mkdir -m 700 "$work"
  fi

  if [[ ! -d $work/nix/store ]]; then
    curl --fail --silent --show-error --location --proto '=https' \
      --output "$work/nix.tar.xz" \
      "https://releases.nixos.org/nix/nix-$nix_version/$tarball.tar.xz"
    if ! echo "$nix_sha256  $work/nix.tar.xz" | sha256sum --check --quiet; then
      rm -f "$work/nix.tar.xz"
      die "the Nix tarball does not match its pinned hash"
    fi
    mkdir -p "$work/nix"
    tar -xJf "$work/nix.tar.xz" -C "$work"
    rm "$work/nix.tar.xz"
    mv "$work/$tarball/.reginfo" "$work/reginfo"
    # Last, because the directory marks the extraction as finished.
    mv "$work/$tarball/store" "$work/nix/store"
  fi

  # The fetcher cache goes to the tmpfs too. Writes below the home directory
  # can fail with EPERM, and a retry would then stop at the same place.
  if ! XDG_CACHE_HOME=$work/cache bwrap \
    --die-with-parent \
    --ro-bind /usr /usr \
    --symlink usr/bin /bin \
    --symlink usr/sbin /sbin \
    --symlink usr/lib /lib \
    --symlink usr/lib64 /lib64 \
    --ro-bind /etc /etc \
    --ro-bind /run /run \
    --bind "$HOME" "$HOME" \
    --bind "$work" "$work" \
    --ro-bind "$repository" "$repository" \
    --bind "$work/nix" /nix \
    --proc /proc \
    --dev /dev \
    --tmpfs /tmp \
    --chdir "$repository" \
    -- "$BASH" "$here/install.sh" --bootstrap-inside; then
    die "the bootstrap failed; run install.sh again to continue from $work"
  fi
  remove_work
}

# The agent's shell reads no startup files and its PATH cannot be extended, but
# it includes /usr/local/bin. Existing files there are kept.
link_commands() {
  local path name
  mkdir -p "$link_dir"
  for path in "$link_dir"/*; do
    if [[ -L $path && $(readlink "$path") == "$profile_bin"/* && ! -e $path ]]; then
      rm "$path"
    fi
  done
  for path in "$profile_bin"/*; do
    name=${path##*/}
    if [[ ! -e $link_dir/$name && ! -L $link_dir/$name ]]; then
      ln -s "$path" "$link_dir/$name"
    fi
  done
}

main() {
  [[ -d /opt/muse && -d /opt/hatch ]] || die "this is not a Muse VM"
  [[ $EUID == 0 ]] || die "run this as root"
  if [[ -e /nix && ! -L /nix ]]; then
    die "/nix exists and is not a symlink to $nix_root"
  fi

  if [[ ! -d $nix_root ]]; then
    # The home directory hands its nogroup down to new directories, and Nix
    # cannot rename read-only directories owned by that group.
    mkdir "$nix_root"
    chgrp root "$nix_root"
    chmod g+s "$nix_root"
  fi
  ln -sfn "$nix_root" /nix

  if [[ -x $profile_bin/nix ]]; then
    # Before applying, so that the commands work even if that fails.
    link_commands
  elif [[ ! -x $bootstrap_nix/bin/nix ]]; then
    bootstrap
  fi

  export PATH=$profile_bin:$bootstrap_nix/bin:$PATH
  # Home Manager stops when this directory is missing.
  mkdir -p /nix/var/nix/profiles/per-user/root

  local generation
  generation=$(nix build --no-link --print-out-paths \
    "$repository#homeConfigurations.muse.activationPackage")
  USER=root HOME_MANAGER_BACKUP_EXT=hm-bak "$generation/activate"

  [[ -x $profile_bin/nix ]] || die "the profile has no nix after activation"
  rm -f "$bootstrap_nix"
  link_commands
}

NIX_CONFIG="$(<"$here/nix.conf")
${NIX_CONFIG:-}"
export NIX_CONFIG

case "${1:-}" in
"") main ;;
--bootstrap-inside) bootstrap_inside ;;
*) die "unknown argument: $1" ;;
esac
