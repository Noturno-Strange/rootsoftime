#!/bin/bash
# Validação pré-commit de qa/ (§7): valida JSON do consolidado e varre segredos com gitleaks.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
CONS="$ROOT/qa/reports/consolidado.json"
if [ -f "$CONS" ]; then
  python3 - "$CONS" <<'PY'
import json, sys
d = json.load(open(sys.argv[1], encoding="utf-8"))
for k in ("resumo", "itens", "conflitos", "limitacoes", "truncado"):
    assert k in d, f"Campo obrigatório ausente em consolidado.json: {k}"
print(f"consolidado.json OK ({d['resumo'].get('total', len(d['itens']))} itens)")
PY
fi
if command -v gitleaks >/dev/null 2>&1; then
  gitleaks detect --source "$ROOT/qa" --no-git --redact --exit-code 1
else
  if grep -rnE "(ghp_|github_pat_|AIza|sk-[A-Za-z0-9]{20}|BEGIN PRIVATE KEY|password\s*=|token\s*=)" "$ROOT/qa/bin" "$ROOT/qa/memory" "$ROOT/qa/reports" 2>/dev/null; then
    echo "[ABORT] Possível segredo encontrado em qa/" >&2
    exit 1
  fi
fi
echo "pre-commit qa/ OK"
