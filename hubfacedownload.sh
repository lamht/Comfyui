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

# 4x UltraSharp
download_model "Kim2091/UltraSharp (4x-UltraSharp.pth)" hf download Kim2091/UltraSharp \
  4x-UltraSharp.pth \
  --local-dir "$BASE/upscale_models"

#https://huggingface.co/BarrenWardo/Upscalers/blob/main/003_realSR_BSRGAN_DFOWMFC_s64w8_SwinIR-L_x4_GAN.pth
download_model "BarrenWardo/Upscalers (003_realSR_BSRGAN_DFOWMFC_s64w8_SwinIR-L_x4_GAN.pth)" hf download BarrenWardo/Upscalers \
  003_realSR_BSRGAN_DFOWMFC_s64w8_SwinIR-L_x4_GAN.pth \
  --local-dir "$BASE/upscale_models"

# https://huggingface.co/FacehugmanIII/4x_foolhardy_Remacri/blob/main/4x_foolhardy_Remacri.pth
download_model "FacehugmanIII/4x_foolhardy_Remacri (4x_foolhardy_Remacri.pth)" hf download FacehugmanIII/4x_foolhardy_Remacri \
  4x_foolhardy_Remacri.pth \
  --local-dir "$BASE/upscale_models"

# Raw downloads (no existence checks)
# We'll call `hf download` and `wget -O` directly so files are always fetched/overwritten.

# ==============================
# DOWNLOAD LORA
# ==============================

# ==============================
# DOWNLOAD LORA (FACE SWAP)
# ==============================
download_model "Alissonerdx/BFS-Best-Face-Swap (bfs_head_v1_flux-klein_9b_step3500_rank128.safetensors)" hf download Alissonerdx/BFS-Best-Face-Swap bfs_head_v1_flux-klein_9b_step3500_rank128.safetensors --local-dir "$BASE/loras"

#https://huggingface.co/dx8152/Flux2-Klein-9B-Consistency/blob/main/Flux2-Klein-9B-consistency-V2.safetensors
download_model "dx8152/Flux2-Klein-9B-Consistency (Flux2-Klein-9B-consistency-V2.safetensors)" hf download dx8152/Flux2-Klein-9B-Consistency Flux2-Klein-9B-consistency-V2.safetensors --local-dir "$BASE/loras"

# CodeFormer
download_model "CodeFormer (codeformer.pth)" wget -O "$BASE/facerestore_models/codeformer.pth" \
  "https://github.com/sczhou/CodeFormer/releases/download/v0.1.0/codeformer.pth"

# ==============================
# DOWNLOAD ADDITIONAL MODELS
# ==============================
# Đăng nhập Hugging Face trước
hf auth login

mkdir -p "$BASE/loras"

# 1
download_model "klein_lora_face1.safetensors" \
hf download goodluck0290/odi klein_lora_face1.safetensors --local-dir "$BASE/loras/flux2"

# 2
download_model "my_lora_klein_002_v3.safetensors" \
hf download goodluck0290/odi my_lora_klein_002_v3.safetensors --local-dir "$BASE/loras/flux2"

# 3
download_model "mylora_klein_002_v4_500.safetensors" \
hf download goodluck0290/odi mylora_klein_002_v4_500.safetensors --local-dir "$BASE/loras/flux2"

# 4
download_model "my_lora_klein_004_000000300.safetensors" \
hf download goodluck0290/odi my_lora_klein_004_000000300.safetensors --local-dir "$BASE/loras/flux2"

# 5
download_model "mylora_klein_003_v3_000002200.safetensors" \
hf download goodluck0290/odi mylora_klein_003_v3_000002200.safetensors --local-dir "$BASE/loras/flux2"

# 6
download_model "mylora_klein_003_v3_000002400.safetensors" \
hf download goodluck0290/odi mylora_klein_003_v3_000002400.safetensors --local-dir "$BASE/loras/flux2"

# 7
download_model "my_lora_klein_004_v2_000001250.safetensors" \
hf download goodluck0290/odi my_lora_klein_004_v2_000001250.safetensors --local-dir "$BASE/loras/flux2"

# 8
download_model "my_lora_klein_004_v2_000001500.safetensors" \
hf download goodluck0290/odi my_lora_klein_004_v2_000001500.safetensors --local-dir "$BASE/loras/flux2"

# 9
download_model "flux2_lora005.safetensors" \
hf download goodluck0290/odi flux2_lora005.safetensors --local-dir "$BASE/loras/flux2"

# 10
download_model "realistic.safetensors" \
hf download goodluck0290/odi realistic.safetensors --local-dir "$BASE/loras/flux2"

# 11
download_model "klein_slider_anatomy.safetensors" \
hf download goodluck0290/odi klein_slider_anatomy.safetensors --local-dir "$BASE/loras/flux2"

# 12
download_model "Flux2209B20DetaiLoRA.safetensors" \
hf download goodluck0290/odi Flux2209B20DetaiLoRA.safetensors --local-dir "$BASE/loras/flux2"

# 13
download_model "f2k_9B_lcs_consist_preview.safetensors" \
hf download goodluck0290/odi f2k_9B_lcs_consist_preview.safetensors --local-dir "$BASE/loras/flux2"

# 14
download_model "flux-2-klein-9b_odi_V1.safetensors" \
hf download goodluck0290/odi flux-2-klein-9b_odi_V1.safetensors --local-dir "$BASE/loras/flux2"

# 15
download_model "flux2_klein_skin_4.safetensors" \
hf download goodluck0290/odi flux2_klein_skin_4.safetensors --local-dir "$BASE/loras/flux2"
# 17
download_model "Klein9b_ultra_real_v5_pro.safetensors" \
hf download goodluck0290/odi Klein9b_ultra_real_v5_pro.safetensors --local-dir "$BASE/loras/flux2"

#https://huggingface.co/Sentinel7/flux2/blob/main/2063193/3030169/FLUX2_KLEIN_UNLOCKED_V2.safetensors
hf download Sentinel7/flux2 \
  2063193/3030169/FLUX2_KLEIN_UNLOCKED_V2.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/flux2/

#https://huggingface.co/Sentinel7/flux2/blob/main/2637012/2960776/pussydiffusion-shaved_innie-f2-klein-9b_v1.safetensors
hf download Sentinel7/flux2 \
  2637012/2960776/pussydiffusion-shaved_innie-f2-klein-9b_v1.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/flux2/

#https://huggingface.co/Sentinel7/flux2/blob/main/2587687/2906998/klein-dildo-7epoc-k3nk.safetensors
hf download Sentinel7/flux2 \
  2587687/2906998/klein-dildo-7epoc-k3nk.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/flux2/

#https://huggingface.co/Sentinel7/flux2/blob/main/1972981/2960556/klein_snofs_v1_4.safetensors
hf download Sentinel7/flux2 \
  1972981/2960556/klein_snofs_v1_4.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/flux2/

#https://huggingface.co/Sentinel7/flux2/blob/main/2027766/2610018/head_swap_flux-klein_9b_000003500.safetensors
hf download Sentinel7/flux2 \
  2027766/2610018/head_swap_flux-klein_9b_000003500.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/flux2/

#https://huggingface.co/Sentinel7/flux2/blob/main/2592240/2912004/Pull_epoch_20.safetensors
hf download Sentinel7/flux2 \
  2592240/2912004/Pull_epoch_20.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/flux2/

#https://huggingface.co/datasets/hardlyworking/Vagina-Vision-Image-Folder-Captions-Included/tree/main

# =========================================================
# DOWNLOAD FLUX.2 KLEIN (DEFAULT)
# =========================================================

# ---------------------------------------------------------
# 1. DIFFUSION MODEL
# ---------------------------------------------------------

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

# ---------------------------------------------------------
# 2. CLIP
# ---------------------------------------------------------

echo "Downloading qwen_3_8b_fp8mixed.safetensors"

download_model "FLUX.2 Qwen3 8B" \
  hf download Comfy-Org/vae-text-encorder-for-flux-klein-9b \
  split_files/text_encoders/qwen_3_8b_fp8mixed.safetensors \
  --local-dir "$BASE/clip"

if [ -f "$BASE/clip/split_files/text_encoders/qwen_3_8b_fp8mixed.safetensors" ]; then
    mv "$BASE/clip/split_files/text_encoders/qwen_3_8b_fp8mixed.safetensors" \
       "$BASE/clip/qwen_3_8b_fp8mixed.safetensors"
fi

# ---------------------------------------------------------
# 3. VAE
# ---------------------------------------------------------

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

echo "✅ Download complete!"
