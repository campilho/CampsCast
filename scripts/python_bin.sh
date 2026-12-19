# CampsCast — qual Python os agendamentos usam. Para `source`, depois de ROOT.
#
# Na produção, uma cópia só do CampsCast (~/CampsCast-cli/python, link para a
# versão em uso, numa pasta só leitura), e não o /usr/local/bin/python3: aquele
# muda com o instalador do python.org ou com o `pip install` de outro projeto
# desta máquina (docs/setup-macos.md). O caminho vem de PYTHON_BIN, do ambiente
# ou do .env; sem ele, vale o python3 do PATH. Do .env só se lê essa linha: o
# plist não pode levar segredo.
PY_BIN="${PYTHON_BIN:-}"
if [[ -z "$PY_BIN" && -f "$ROOT/.env" ]]; then
  PY_BIN="$(sed -n 's/^PYTHON_BIN=//p' "$ROOT/.env" | tail -1 | tr -d "\"'\r")"
fi
if [[ -n "$PY_BIN" ]]; then
  [[ -x "$PY_BIN" ]] || { echo "ERRO: PYTHON_BIN aponta para $PY_BIN, que não existe ou não executa." >&2; exit 1; }
else
  PY_BIN="$(command -v python3 || true)"
  [[ -n "$PY_BIN" ]] || { echo "ERRO: 'python3' não está no PATH." >&2; exit 1; }
fi
