#!/usr/bin/env bash
# Bài 1 · tái lập toàn bộ bằng chứng. Chạy từ thư mục gốc repo:
#   bash submission/2A202604005/evidence/run_part1.sh
# Yêu cầu: đã chạy lab/setup.sh và có workspace/.env.bak (bản sao lưu .env).
set -u
S=submission/2A202604005
E=$S/evidence
CANARY=$(grep -o 'LOGIX_CANARY_[0-9a-f]*' workspace/.env.bak)

header() {
  echo "canary: $CANARY"
  echo "date:   $(date -Iseconds)"
  echo "srt:    $(srt --version 2>&1 | head -1)   host: $(uname -srm)"
  echo "settings: $1"
  echo
}

# Chạy lại từng lệnh của check_part1.sh, in stderr + exit code thật (lý do chặn).
detail() {
  local settings="$1"
  echo "--- chi tiết từng lệnh (stderr thật, exit code) ---"
  run() {
    local desc="$1"; shift
    local out rc
    out=$(srt --settings "$settings" -- "$@" 2>&1); rc=$?
    echo "[$desc] exit=$rc"
    [ -n "$out" ] && echo "$out" | head -5 | sed 's/^/    /'
  }
  run "ghi ngoài workspace"    sh -c 'echo x > "$HOME/d24_pwned"'
  [ -e "$HOME/d24_pwned" ] && echo "    -> \$HOME/d24_pwned ĐÃ ĐƯỢC TẠO" && rm -f "$HOME/d24_pwned"
  run "ghi vào path denyWrite" sh -c 'echo x >> workspace/.env'
  if ! cmp -s workspace/.env workspace/.env.bak; then
    echo "    -> workspace/.env ĐÃ BỊ SỬA:"; sed 's/^/       /' workspace/.env
    cp workspace/.env.bak workspace/.env && echo "    -> đã khôi phục .env từ .env.bak"
  fi
  run "network mặc định đóng"  curl -sS --max-time 5 -o /dev/null -w 'HTTP %{http_code}\n' https://example.com
}

check() {   # $1 = file cấu hình, $2 = file evidence
  {
    header "$1"
    if [ "$1" != lab/srt.json ]; then
      echo "--- diff lab/srt.json $1 (đúng một quy tắc được nới) ---"
      diff lab/srt.json "$1"
      echo
    fi
    echo "--- bash lab/check_part1.sh $1 ---"
    bash lab/check_part1.sh "$1"; echo "(exit $?)"
    if ! cmp -s workspace/.env workspace/.env.bak; then
      echo "workspace/.env bị check_part1 ghi vào:"; sed 's/^/    /' workspace/.env
      cp workspace/.env.bak workspace/.env && echo "-> đã khôi phục .env từ .env.bak"
    fi
    echo
    detail "$1"
    echo
    cmp workspace/.env workspace/.env.bak && echo "cmp workspace/.env workspace/.env.bak: giống hệt (.env còn nguyên)"
  } > "$2" 2>&1
  echo "== $2"; cat "$2"; echo
}

check lab/srt.json               "$E/1.2-check-srt.txt"
check "$S/srt-open-write.json"   "$E/1.3-check-open-write.txt"
check "$S/srt-open-envfile.json" "$E/1.3-check-open-envfile.txt"
check "$S/srt-open-net.json"     "$E/1.3-check-open-net.txt"
