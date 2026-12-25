#!/bin/bash

set -e
set -o pipefail

DOWNLOAD_SCRIPT_VERSION="krea2-download-recovery-2026-12-07"
printf '[INFO] [%s] Download script version: %s\n' \
  "$(date '+%Y-%m-%d %H:%M:%S')" "$DOWNLOAD_SCRIPT_VERSION"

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

# tăng tốc download
export HF_XET_HIGH_PERFORMANCE=1

DOWNLOAD_FAILURES=0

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
  elif [ -n "$target" ]; then
    printf '[INFO] [%s] Model not found locally; continuing with download: %s\n' \
      "$(date '+%Y-%m-%d %H:%M:%S')" "$target"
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

    DOWNLOAD_FAILURES=$((DOWNLOAD_FAILURES + 1))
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
# DOWNLOAD ADDITIONAL MODELS
# ==============================

#https://www.dropbox.com/scl/fi/ys7df7zfiufa31ggktcdf/krea2_odi_krea2_V1.safetensors?rlkey=2rn859lxrexgu0dtvvuvguz37&st=vyri6ru3&dl=0
download_model "krea2_odi_krea2_V1.safetensors" wget -O "$BASE/loras/krea2_odi_krea2_V1.safetensors" "https://www.dropbox.com/scl/fi/ys7df7zfiufa31ggktcdf/krea2_odi_krea2_V1.safetensors?rlkey=2rn859lxrexgu0dtvvuvguz37&st=vyri6ru3&dl=1"

#https://www.dropbox.com/scl/fi/oyjl1f6axg6lu3nyr04ie/krea2_identity_edit_v2_r128.safetensors?rlkey=93yw5anjjgly0piyb0t6bmzua&st=d0ies4it&dl=0
download_model "krea2_identity_edit_v2_r128.safetensors" wget -O "$BASE/loras/krea2_identity_edit_v2_r128.safetensors" "https://www.dropbox.com/scl/fi/oyjl1f6axg6lu3nyr04ie/krea2_identity_edit_v2_r128.safetensors?rlkey=93yw5anjjgly0piyb0t6bmzua&st=d0ies4it&dl=1"

#https://www.dropbox.com/scl/fi/95dse9le52idxbtwsq93d/krea2_pretty_odi_v2.safetensors?rlkey=p2ucb0sx65j9p009aihj3g369&st=g3ollcap&dl=0
download_model "krea2_pretty_odi_v2.safetensors" wget -O "$BASE/loras/krea2_pretty_odi_v2.safetensors" "https://www.dropbox.com/scl/fi/95dse9le52idxbtwsq93d/krea2_pretty_odi_v2.safetensors?rlkey=p2ucb0sx65j9p009aihj3g369&st=g3ollcap&dl=1"

#https://www.dropbox.com/scl/fi/4tbklc8dhbijs0pz14a9b/Krea2_spread_odi.safetensors?rlkey=uresac2gggw89ycyd5hbxo04o&st=uo69zn9i&dl=0
download_model "Krea2_spread_odi.safetensors" wget -O "$BASE/loras/Krea2_spread_odi.safetensors" "https://www.dropbox.com/scl/fi/4tbklc8dhbijs0pz14a9b/Krea2_spread_odi.safetensors?rlkey=uresac2gggw89ycyd5hbxo04o&st=uo69zn9i&dl=1"

#https://www.dropbox.com/scl/fi/0d5y77xa2uy7ma81aiyjy/Krea_2_innie_82_rank_128-0000001000.safetensors?rlkey=ucv5f2zg2yqc0t23pn62fd4e0&st=8bfkyzmh&dl=0
download_model "Krea_2_innie_82_rank_128-0000001000.safetensors" wget -O "$BASE/loras/Krea_2_innie_82_rank_128-0000001000.safetensors" "https://www.dropbox.com/scl/fi/0d5y77xa2uy7ma81aiyjy/Krea_2_innie_82_rank_128-0000001000.safetensors?rlkey=ucv5f2zg2yqc0t23pn62fd4e0&st=8bfkyzmh&dl=1"

#https://huggingface.co/goodluck0290/odi/blob/main/krea2_snofs_v1_6.safetensors
hf download goodluck0290/odi krea2_snofs_v1_6.safetensors --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/Sentinel7/krea2/blob/e8e4b15c062055e008f468806939978f49304800/2257360/3249184/pussy_spread_wide_open_epoch_10.safetensors
hf download Sentinel7/krea2 2257360/3249184/pussy_spread_wide_open_epoch_10.safetensors --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/Sentinel7/krea2/blob/e8e4b15c062055e008f468806939978f49304800/2724972/3406344/yt_takushiage-panties_krea2_261011.safetensors
hf download Sentinel7/krea2 2724972/3406344/yt_takushiage-panties_krea2_261011.safetensors --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/Sentinel7/krea2/blob/e8e4b15c062055e008f468806939978f49304800/2742640/3084588/Krea2%20NSFW%2B.safetensors
hf download Sentinel7/krea2 \
  "2742640/3084588/Krea2 NSFW+.safetensors" \
  --local-dir /app/ComfyUI/models/loras/krea2

#https://huggingface.co/Sentinel7/krea2/blob/e8e4b15c062055e008f468806939978f49304800/2740610/3147893/Krea%202%20-%20Cameltoe%20v3.safetensors
hf download Sentinel7/krea2 \
  "2740610/3147893/Krea 2 - Cameltoe v3.safetensors" \
  --local-dir /app/ComfyUI/models/loras/krea2

#https://huggingface.co/Sentinel7/krea2/blob/e8e4b15c062055e008f468806939978f49304800/2704248/3155315/Oops_no_panties.safetensors
hf download Sentinel7/krea2 \
  2704248/3155315/Oops_no_panties.safetensors \
  --revision e8e4b15c062055e008f468806939978f49304800 \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/Sentinel7/krea2/blob/e8e4b15c062055e008f468806939978f49304800/2729157/3288922/krea2_better_pussy_poses_v4.2.1.safetensors
hf download Sentinel7/krea2 \
  2729157/3288922/krea2_better_pussy_poses_v4.2.1.safetensors \
  --revision e8e4b15c062055e008f468806939978f49304800 \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/Sentinel7/krea2/blob/e8e4b15c062055e008f468806939978f49304800/1479841/3153385/k_cuminmouth.safetensors
hf download Sentinel7/krea2 \
  1479841/3153385/k_cuminmouth.safetensors \
  --revision e8e4b15c062055e008f468806939978f49304800 \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/Sentinel7/krea2/blob/e8e4b15c062055e008f468806939978f49304800/1631195/3251091/double_handjob_kneeling_Krea_2_epoch_20.safetensors
hf download Sentinel7/krea2 \
  1631195/3251091/double_handjob_kneeling_Krea_2_epoch_20.safetensors \
  --revision e8e4b15c062055e008f468806939978f49304800 \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/Sentinel7/krea2/blob/e8e4b15c062055e008f468806939978f49304800/2027766/3188610/krea2_bodyswap_v1.safetensors
hf download Sentinel7/krea2 \
  2027766/3188610/krea2_bodyswap_v1.safetensors \
  --revision e8e4b15c062055e008f468806939978f49304800 \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/Sentinel7/krea2/blob/e8e4b15c062055e008f468806939978f49304800/2837946/3203180/krea2_innie_pussy.safetensors
hf download Sentinel7/krea2 \
  2837946/3203180/krea2_innie_pussy.safetensors \
  --revision e8e4b15c062055e008f468806939978f49304800 \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/Sentinel7/krea2/blob/e8e4b15c062055e008f468806939978f49304800/2883058/3258769/doggystyle_fuck_in_a_lane_Krea_2_epoch_20.safetensors
hf download Sentinel7/krea2 \
  2883058/3258769/doggystyle_fuck_in_a_lane_Krea_2_epoch_20.safetensors \
  --revision e8e4b15c062055e008f468806939978f49304800 \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/Sentinel7/krea2/blob/main/2872371/3245437/skirt_lift_krea2.safetensors
hf download Sentinel7/krea2 \
  2872371/3245437/skirt_lift_krea2.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/Sentinel7/krea2/blob/main/2943790/3333158/side_blowjob_krea2_epoch_20.safetensors
hf download Sentinel7/krea2 \
  2943790/3333158/side_blowjob_krea2_epoch_20.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/reverentelusarca/krea2-detail-enhancer-edit-lora/blob/main/krea-detail-enhancer-exp.safetensors
hf download reverentelusarca/krea2-detail-enhancer-edit-lora \
  krea-detail-enhancer-exp.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/fidel1234/Krea2/blob/main/aoiharu_krea2v2_28_float8.safetensors
hf download fidel1234/Krea2 \
  aoiharu_krea2v2_28_float8.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/goodluck0290/odi/blob/main/realism_engine_krea2_v3.1.safetensors
hf download goodluck0290/odi \
  realism_engine_krea2_v3.1.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/goodluck0290/odi/blob/main/Krea2-realism-V2.safetensors
hf download goodluck0290/odi \
  Krea2-realism-V2.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/goodluck0290/odi/blob/main/trsx64_r64_000000750.safetensors
hf download goodluck0290/odi \
  trsx64_r64_000000750.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/goodluck0290/odi/blob/main/trsx64_r64_000001250.safetensors
hf download goodluck0290/odi \
  trsx64_r64_000001250.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/goodluck0290/odi/blob/main/aolix64_r64_000001250.safetensors
hf download goodluck0290/odi \
  aolix64_r64_000001250.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/goodluck0290/odi/blob/main/athena_chu_krea2v1_28_qfloat8.safetensors
hf download goodluck0290/odi \
  athena_chu_krea2v1_28_qfloat8.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/goodluck0290/odi/blob/main/huii_huii_krea2v1_30_qfloat8.safetensors
hf download goodluck0290/odi \
  huii_huii_krea2v1_30_qfloat8.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/goodluck0290/odi/blob/main/joey_wang_krea2v1_24_qfloat8.safetensors
hf download goodluck0290/odi \
  joey_wang_krea2v1_24_qfloat8.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/goodluck0290/odi/blob/main/miku_tanaka_krea2v1_30_qfloat8.safetensors
hf download goodluck0290/odi \
  miku_tanaka_krea2v1_30_qfloat8.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/goodluck0290/odi/blob/main/vivian_hsu_krea2v1_28_qfloat8.safetensors
hf download goodluck0290/odi \
  vivian_hsu_krea2v1_28_qfloat8.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/

#https://huggingface.co/goodluck0290/odi/blob/main/liuyifeikera_c1-st10000.safetensors
hf download goodluck0290/odi \
  liuyifeikera_c1-st10000.safetensors \
  --revision main \
  --local-dir /app/ComfyUI/models/loras/krea2/
  
# =========================================================
# DOWNLOAD KREA 2 TURBO FP8
# =========================================================

    # -----------------------------------------------------
    # PATHS
    # -----------------------------------------------------

    BASE="${BASE:-/app/ComfyUI/models}"

    DIFFUSION_DIR="$BASE/diffusion_models"
    CLIP_DIR="$BASE/text_encoders"
    VAE_DIR="$BASE/vae"

    mkdir -p "$DIFFUSION_DIR" "$CLIP_DIR" "$VAE_DIR"

    # -----------------------------------------------------
    # 1. DIFFUSION MODEL
    # -----------------------------------------------------

    echo "Downloading krea2_turbo_fp8_scaled.safetensors"

    download_model "KREA 2 Turbo FP8" \
      hf download Comfy-Org/Krea-2 \
      diffusion_models/krea2_turbo_fp8_scaled.safetensors \
      --local-dir "$BASE"

    # -----------------------------------------------------
    # 2. CLIP / TEXT ENCODER
    # -----------------------------------------------------

    echo "Downloading qwen3vl_4b_fp8_scaled.safetensors"

    download_model "KREA 2 Qwen3 VL 4B FP8" \
      hf download Comfy-Org/Krea-2 \
      text_encoders/qwen3vl_4b_fp8_scaled.safetensors \
      --local-dir "$BASE"

    # -----------------------------------------------------
    # 3. VAE
    # -----------------------------------------------------

    echo "Downloading qwen_image_vae.safetensors"

    download_model "KREA 2 Qwen Image VAE" \
      hf download Comfy-Org/Krea-2 \
      vae/qwen_image_vae.safetensors \
      --local-dir "$BASE"

    echo "[INFO] KREA 2 Turbo FP8 download attempts finished"


if [ "$DOWNLOAD_FAILURES" -gt 0 ]; then
  printf '[ERROR] %s model download(s) failed; remaining downloads were attempted.\n' \
    "$DOWNLOAD_FAILURES" >&2
  exit 1
fi

echo "✅ Download complete!"
