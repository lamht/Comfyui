#!/bin/bash

set -e
set -o pipefail

# ==============================
# SET TOKEN
# ==============================
# export HF_TOKEN=hf_your_token_here

# ==============================
# INSTALL HF CLI (hf)
# ==============================
# đảm bảo PATH có hf
export PATH="/root/.local/bin:$PATH"

if ! command -v hf >/dev/null 2>&1; then
  curl -LsSf https://hf.co/cli/install.sh | bash
fi

## INSTALLATION GDOWN (Colab only)
if [ "${COLAB:-}" = "1" ] && ! command -v gdown >/dev/null 2>&1; then
  pip install -q gdown
fi

# tăng tốc download
export HF_XET_HIGH_PERFORMANCE=1

download_model() {
  local model="$1"
  shift

  local start_time end_time elapsed status target=""

  if [ "$1" = "hf" ] && [ "$2" = "download" ]; then
    local local_dir="" requested_file="" expect_local_dir=0 argument_index=0
    for arg in "$@"; do
      argument_index=$((argument_index + 1))
      if [ "$argument_index" -le 3 ]; then
        continue
      fi
      if [ "$expect_local_dir" = "1" ]; then
        local_dir="$arg"
        expect_local_dir=0
      elif [ "$arg" = "--local-dir" ]; then
        expect_local_dir=1
      elif [[ "$arg" != -* ]] && [ -z "$requested_file" ]; then
        requested_file="$arg"
      fi
    done
    if [ -n "$local_dir" ] && [ -n "$requested_file" ]; then
      target="$local_dir/$requested_file"
      if [[ "$requested_file" == split_files/* ]]; then
        local relocated_target="$local_dir/${requested_file##*/}"
        if [ -s "$relocated_target" ]; then
          target="$relocated_target"
        fi
      fi
    fi
  else
    local previous=""
    for arg in "$@"; do
      if [ "$previous" = "-O" ]; then
        target="$arg"
        break
      fi
      previous="$arg"
    done
  fi

  if [ -n "$target" ] && [ -s "$target" ]; then
    printf '[INFO] [%s] Skipping existing file: %s\n' \
      "$(date '+%Y-%m-%d %H:%M:%S')" "$target"
    return 0
  fi

  start_time=$(date +%s)

  printf '[INFO] [%s] Starting download: %s\n' \
    "$(date '+%Y-%m-%d %H:%M:%S')" "$model"

  if "$@"; then
    end_time=$(date +%s)
    elapsed=$((end_time - start_time))

    printf '[INFO] [%s] Finished download: %s (Time: %02d:%02d:%02d)\n' \
      "$(date '+%Y-%m-%d %H:%M:%S')" \
      "$model" \
      "$((elapsed / 3600))" \
      "$(((elapsed % 3600) / 60))" \
      "$((elapsed % 60))"
  else
    status=$?
    end_time=$(date +%s)
    elapsed=$((end_time - start_time))

    printf '[ERROR] [%s] Download failed (exit %s): %s (Elapsed: %02d:%02d:%02d)\n' \
      "$(date '+%Y-%m-%d %H:%M:%S')" \
      "$status" "$model" \
      "$((elapsed / 3600))" \
      "$(((elapsed % 3600) / 60))" \
      "$((elapsed % 60))" >&2

    return "$status"
  fi
}

# ==============================
# LOGIN
# ==============================
if [ -n "$HF_TOKEN" ]; then
  hf auth login --token "$HF_TOKEN"
else
  echo "[WARN] No HF_TOKEN provided, downloading public models only"
fi

# ==============================
# BASE PATH
# ==============================
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
if [ -z "$COMFY_PATH" ]; then
    export COMFY_PATH="$SCRIPT_DIR/ComfyUI"
    echo "[INFO] COMFY_PATH set to: $COMFY_PATH"
else
    echo "[INFO] COMFY_PATH already set: $COMFY_PATH"
fi
export BASE="$COMFY_PATH/models"

mkdir -p "$BASE/loras" "$BASE/checkpoints" "$BASE/clip" "$BASE/vae" "$BASE/upscale_models" "$BASE/facerestore_models"



# ==============================
# DOWNLOAD LORA
# ==============================

# ==============================
# DOWNLOAD LORA (FACE SWAP)
# ==============================

#https://www.dropbox.com/scl/fi/9jsopj6oxqtva4mbuvi1w/Flux3_klein_facial_texture_10000.safetensors?rlkey=xdevnl7xbflkfrztlgvr3e1q9&st=z3hrkyp3&dl=0
# download_model "Flux3_klein_facial_texture_10000.safetensors" wget -O "$BASE/loras/flux3/Flux3_klein_facial_texture_10000.safetensors" "https://www.dropbox.com/scl/fi/9jsopj6oxqtva4mbuvi1w/Flux3_klein_facial_texture_10000.safetensors?rlkey=xdevnl7xbflkfrztlgvr3e1q9&st=z3hrkyp3&dl=1"

#https://www.dropbox.com/scl/fi/6tju727bm7497g5gd43op/flux-3-image-klein-consistency.safetensors?rlkey=5lsuj65s8q4j4oednfo2gwgp9&st=hwnjbfb5&dl=0
#download_model "flux-3-image-klein-consistency.safetensors" wget -O "$BASE/loras/flux3/flux-3-image-klein-consistency.safetensors" "https://www.dropbox.com/scl/fi/6tju727bm7497g5gd43op/flux-3-image-klein-consistency.safetensors?rlkey=5lsuj65s8q4j4oednfo2gwgp9&st=hwnjbfb5&dl=1"

hf download ausboss/FLUX-3-Image-Klein-Consistency-LoRA flux-3-image-klein-consistency.safetensors --local-dir /app/ComfyUI/models/loras/flux3
hf download ausboss/FLUX-3-Image-Klein-Restore-LoRA flux-3-image-klein-restore.safetensors --local-dir /app/ComfyUI/models/loras/flux3
hf download goodluck0290/odi Pussfix_flux3_klein_face_rank32_3000.safetensors --local-dir /app/ComfyUI/models/loras/flux3

#https://huggingface.co/yang520333/Flux3-image-klein-natural-facial-skin-texture-lora/blob/main/Flux3%20image%20klein%20Natural%20facial%20skin%20texture_10000.safetensors
hf download yang520333/Flux3-image-klein-natural-facial-skin-texture-lora \
  "Flux3 image klein Natural facial skin texture_10000.safetensors" \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/flux3

#https://huggingface.co/goodluck0290/odi/blob/main/flux3_trsx64_003_r64_768_000001250.safetensors
hf download goodluck0290/odi \
  flux3_trsx64_003_r64_768_000001250.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/flux3
#https://huggingface.co/goodluck0290/odi/blob/main/flux3_trsx64_003_r64_768_000001750.safetensors
hf download goodluck0290/odi \
  flux3_trsx64_003_r64_768_000001750.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/flux3
  
#https://huggingface.co/datasets/hardlyworking/Vagina-Vision-Image-Folder-Captions-Included/tree/main
# =========================================================
# DETECT FLUX VERSION
# =========================================================

# Default: FLUX.2
USE_FLUX3=1

# Check environment capability
if [ "${FLUX3:-0}" = "1" ] || [ "${USE_FLUX3:-0}" = "1" ]; then
    USE_FLUX3=1
fi

if [ "$USE_FLUX3" = "1" ]; then
    echo "[INFO] FLUX.3 environment detected"
else
    echo "[INFO] FLUX.3 not detected - using FLUX.2"
fi


# =========================================================
# DOWNLOAD FLUX.3 KLEIN
# =========================================================

if [ "$USE_FLUX3" = "1" ]; then

    REPO="black-forest-labs/flux-3-image-klein-comfy"

    # -----------------------------------------------------
    # 1. DIFFUSION MODEL
    # -----------------------------------------------------

    echo "Downloading FLUX.3 diffusion model"

    download_model "FLUX.3 Klein Diffusion INT8" \
      hf download "$REPO" \
      diffusion_models/flux3-image-klein-int8-convrot.safetensors \
      --local-dir "$BASE"

    
    # -----------------------------------------------------
    # 3. CLIP
    # -----------------------------------------------------

    echo "Downloading FLUX.3 Qwen3-VL"

    download_model "FLUX.3 Qwen3-VL 4B INT8" \
      hf download "$REPO" \
      text_encoders/qwen3vl_4b_int8_convrot.safetensors \
      --local-dir "$BASE"

    # -----------------------------------------------------
    # 4. VAE
    # -----------------------------------------------------

    echo "Downloading FLUX.3 VAE"

    download_model "FLUX.3 Klein VAE" \
      hf download "$REPO" \
      vae/flux2-vae.safetensors \
      --local-dir "$BASE"
    
    # -----------------------------------------------------
    # 2. PROMPT UPSAMPLER
    # -----------------------------------------------------

    echo "Downloading FLUX.3 Prompt Upsampler"

    download_model "FLUX.3 Qwen3.5 9B Prompt Upsampler W4A8" \
      hf download "$REPO" \
      text_encoders/qwen3.5_9b_flux3_prompt_upsampler_w4a8.safetensors \
      --local-dir "$BASE"

    echo "[INFO] FLUX.3 download completed"


# =========================================================
# DOWNLOAD FLUX.2 KLEIN (DEFAULT)
# =========================================================

else

    # -----------------------------------------------------
    # 1. DIFFUSION MODEL
    # -----------------------------------------------------

    echo "Downloading flux-2-klein-9b-fp8.safetensors"

    if [ "${COLAB:-}" = "1" ]; then
        echo "[INFO] Downloading using gdown for Colab"

        download_model "FLUX.2 Klein 9B FP8" \
          gdown --continue \
          "1vOVw0uXxjhpwy1Q2QyHmRsvegLMc5VTG" \
          -O "/app/ComfyUI/models/diffusion_models/flux-2-klein-9b-fp8.safetensors"
    else
        download_model "FLUX.2 Klein 9B FP8" \
          hf download black-forest-labs/FLUX.2-klein-9b-fp8 \
          flux-2-klein-9b-fp8.safetensors \
          --local-dir "$BASE/diffusion_models"
    fi

    # -----------------------------------------------------
    # 2. CLIP
    # -----------------------------------------------------

    echo "Downloading qwen_3_8b_fp8mixed.safetensors"

    download_model "FLUX.2 Qwen3 8B" \
      hf download Comfy-Org/vae-text-encorder-for-flux-klein-9b \
      split_files/text_encoders/qwen_3_8b_fp8mixed.safetensors \
      --local-dir "$BASE/clip"

    if [ -f "$BASE/clip/split_files/text_encoders/qwen_3_8b_fp8mixed.safetensors" ]; then
        mv "$BASE/clip/split_files/text_encoders/qwen_3_8b_fp8mixed.safetensors" \
           "$BASE/clip/qwen_3_8b_fp8mixed.safetensors"
    fi

    # -----------------------------------------------------
    # 3. VAE
    # -----------------------------------------------------

    echo "Downloading flux2-vae.safetensors"

    download_model "FLUX.2 Klein VAE" \
      hf download Comfy-Org/vae-text-encorder-for-flux-klein-9b \
      split_files/vae/flux2-vae.safetensors \
      --local-dir "$BASE/vae"

    if [ -f "$BASE/vae/split_files/vae/flux2-vae.safetensors" ]; then
        mv "$BASE/vae/split_files/vae/flux2-vae.safetensors" \
           "$BASE/vae/flux2-vae.safetensors"
    fi

    echo "[INFO] FLUX.2 download completed"

fi

echo "✅ Download complete!"
