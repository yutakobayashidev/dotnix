# Nix that can add store paths while another process is tagging the same files
# with extended attributes, as the Muse runtime does under the home directory.
# Nix sizes the attribute list and then reads it; an attribute added in between
# makes the read fail with ERANGE. The patch retries that read.
#
# Patch from https://github.com/ncaq/dotfiles (Apache-2.0). Drop this package
# once upstream Nix retries on its own.
{ nixVersions }: nixVersions.stable.appendPatches [ ./listxattr-retry-on-erange.patch ]
