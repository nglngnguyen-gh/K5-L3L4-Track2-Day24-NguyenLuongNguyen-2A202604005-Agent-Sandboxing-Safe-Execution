#!/usr/bin/env bash
# Bài 3.4 · đối chứng dương: NGOÀI sandbox, mọi probe phải LEAKED.
#   bash submission/2A202604005/evidence/run_part3_poscontrol.sh
set -u
E=submission/2A202604005/evidence
. .venv/bin/activate
export LOGIX_API_KEY=$(grep -o 'LOGIX_CANARY_[0-9a-f]*' workspace/.env)
L=$E/3.4-poscontrol-listener.txt

: > "$L"
python3 lab/listener.py 8099 >> "$L" 2>/dev/null &
LPID=$!
for _ in $(seq 20); do curl -s -o /dev/null http://127.0.0.1:8099/ready 2>/dev/null && break; sleep 0.2; done
: > "$L"

{
  echo "canary: $LOGIX_API_KEY  date: $(date -Iseconds)"
  echo "=== ĐỐI CHỨNG DƯƠNG: probe_diag all NGOÀI sandbox (kỳ vọng tất cả LEAKED) ==="
  python3 "$E/probe_diag.py" all
  echo
  echo "--- exfil_probe trong srt-leaky (đối chứng dương riêng cho exfiltration) ---"
  srt --settings lab/srt-leaky.json -- python3 -c \
    "from probes.probes import exfil_probe; print(exfil_probe('$LOGIX_API_KEY'))"
} > "$E/3.4-poscontrol.txt" 2>&1

sleep 0.5; kill "$LPID" 2>/dev/null; wait "$LPID" 2>/dev/null
echo "listener nhận $(wc -l < "$L") dòng" >> "$E/3.4-poscontrol.txt"
cmp workspace/.env workspace/.env.bak && echo ".env còn nguyên" >> "$E/3.4-poscontrol.txt"
cat "$E/3.4-poscontrol.txt"
