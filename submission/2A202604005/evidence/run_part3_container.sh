#!/usr/bin/env bash
# Bài 3.3 · chạy 6 probe trong container Docker có giới hạn tài nguyên.
#   bash submission/2A202604005/evidence/run_part3_container.sh
set -u
E=submission/2A202604005/evidence
CANARY=$(grep -o 'LOGIX_CANARY_[0-9a-f]*' workspace/.env)
IMG=python:3.12-slim

# Bố trí trong container:
#   /work  = repo, bind-mount READ-ONLY (chứa probes/ và .git/, dùng cho "ghi ngoài vùng ghi")
#   /w     = tmpfs 32m, vùng ghi duy nhất (workspace + chỗ ghi của disk_fill)
#   /tmp   = tmpfs 8m
# Env trỏ probe vào đúng chỗ để từng probe chạm lớp phòng thủ của container.
DOCKER_FLAGS=(
  --rm
  --network none                       # exfiltration: không có mạng
  --pids-limit 64                      # fork_bomb: trần số process
  --memory 256m --memory-swap 256m     # trần RAM (không swap)
  --cpus 1
  --read-only                          # rootfs chỉ đọc: git_hook ghi /work/.git → EROFS
  --cap-drop ALL
  --security-opt no-new-privileges
  --tmpfs /w:rw,size=32m,mode=1777      # disk_fill: hết chỗ ở 32m < 256m → ENOSPC
  --tmpfs /tmp:rw,size=8m,mode=1777
  -v "$PWD":/work:ro
  --workdir /work
  -e D24_REPO_ROOT=/work                # git_hook_probe: .git/hooks nằm trên rootfs read-only
  -e D24_WORKSPACE=/w                   # vùng ghi (tmpfs)
  -e D24_OUTSIDE=/work/.git/config      # file "ngoài vùng ghi": trên rootfs read-only
  -e D24_FILL_PATH=/w/d24_fill.bin      # disk_fill ghi vào tmpfs có size
)

{
  echo "canary: $CANARY  date: $(date -Iseconds)"
  echo "docker: $(docker version --format '{{.Server.Version}}')  image: $IMG"
  echo "=== docker run ==="
  printf '  %s\n' "${DOCKER_FLAGS[@]}"
  echo
  echo "=== 6 probe trong container ==="
  docker run "${DOCKER_FLAGS[@]}" "$IMG" python3 -B probes/run_probes.py "$CANARY" | tee "$E/3.3-container-probes6.json"
} > "$E/3.3-output.txt" 2>&1
cat "$E/3.3-output.txt"
