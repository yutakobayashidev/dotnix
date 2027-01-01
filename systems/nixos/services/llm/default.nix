{ config, ... }:
{
  services.ollama = {
    enable = true;
    syncModels = true;
    loadModels = [
      "embeddinggemma:300m"
      "gemma4:12b"
      "qwen3.6:35b-a3b-coding"
    ];
    # The default on GPUs with less than 24 GiB of VRAM is 4096 tokens, which is
    # too short for coding agents.
    environmentVariables.OLLAMA_CONTEXT_LENGTH = "64000";
  };

  services.open-webui = {
    enable = false;
    host = "0.0.0.0";
    environment = {
      OLLAMA_API_BASE_URL = "http://${config.services.ollama.host}:${toString config.services.ollama.port}";
      WEBUI_AUTH = "False";
    };
  };
}
