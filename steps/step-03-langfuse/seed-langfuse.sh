#!/bin/bash
# ============================================================
# Seed LangFuse — Crea usuario, organizacion, proyecto y API keys
# ============================================================
# Se ejecuta despues de que LangFuse este listo.
# Crea los datos iniciales necesarios para que el proxy
# pueda enviar traces sin configuracion manual.
#
# Credenciales creadas:
#   UI:  admin@kcd-peru.local / Kcd2026!demo
#   API: pk-lf-kcd-demo / sk-lf-kcd-demo-2026
# ============================================================
set -euo pipefail

NAMESPACE="observability"

GREEN='\033[0;32m'
YELLOW='\033[0;33m'
RESET='\033[0m'

# Verificar que PostgreSQL esta listo
PG_POD=$(kubectl get pods -n "${NAMESPACE}" -l app.kubernetes.io/name=postgresql -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
if [ -z "${PG_POD}" ]; then
    echo -e "${YELLOW}  ⚠ PostgreSQL no encontrado, saltando seed${RESET}"
    exit 0
fi

# Verificar si ya hay datos (idempotente)
USER_COUNT=$(kubectl exec -n "${NAMESPACE}" "${PG_POD}" -- bash -c \
    "PGPASSWORD=langfuse-kcd-2026 psql -U langfuse -d langfuse -t -A -c \"SELECT count(*) FROM users;\"" 2>/dev/null || echo "0")

if [ "${USER_COUNT}" -gt 0 ] 2>/dev/null; then
    echo -e "${GREEN}  ✓ LangFuse ya tiene datos (${USER_COUNT} usuarios) — saltando seed${RESET}"
    exit 0
fi

echo -e "${YELLOW}  → Creando datos iniciales en LangFuse...${RESET}"

# Generar hashes para password y API key
# Requiere Python3 con bcrypt instalado
HASHES=$(python3 -c "
import hashlib
try:
    import bcrypt
except ImportError:
    import subprocess, sys
    subprocess.check_call([sys.executable, '-m', 'pip', 'install', '--break-system-packages', '-q', 'bcrypt'])
    import bcrypt

# Password hash para el usuario
pw_hash = bcrypt.hashpw(b'Kcd2026!demo', bcrypt.gensalt(rounds=10)).decode()

# API key hashes
sk = 'sk-lf-kcd-demo-2026'
salt = 'kcd-peru-2026-salt'
sk_bcrypt = bcrypt.hashpw(sk.encode(), bcrypt.gensalt(rounds=11)).decode()
salt_sha = hashlib.sha256(salt.encode('utf-8')).hexdigest()
sk_fast = hashlib.sha256((sk + salt_sha).encode()).hexdigest()

print(f'{pw_hash}')
print(f'{sk_bcrypt}')
print(f'{sk_fast}')
" 2>/dev/null)

PW_HASH=$(echo "$HASHES" | sed -n '1p')
SK_BCRYPT=$(echo "$HASHES" | sed -n '2p')
SK_FAST=$(echo "$HASHES" | sed -n '3p')

if [ -z "${PW_HASH}" ] || [ -z "${SK_BCRYPT}" ] || [ -z "${SK_FAST}" ]; then
    echo -e "${YELLOW}  ⚠ No se pudieron generar hashes (¿falta python3/bcrypt?) — saltando seed${RESET}"
    echo -e "${YELLOW}    Puedes crear un usuario manualmente en http://localhost:3000 (Sign Up)${RESET}"
    exit 0
fi

# Escapar $ para SQL
PW_HASH_ESC=$(echo "$PW_HASH" | sed 's/\$/\\$/g')
SK_BCRYPT_ESC=$(echo "$SK_BCRYPT" | sed 's/\$/\\$/g')

kubectl exec -n "${NAMESPACE}" "${PG_POD}" -- bash -c "PGPASSWORD=langfuse-kcd-2026 psql -U langfuse -d langfuse <<'EOSQL'
-- Usuario admin
INSERT INTO users (id, name, email, password, email_verified, admin)
VALUES ('user-kcd-001', 'KCD Admin', 'admin@kcd-peru.local',
  '${PW_HASH}', NOW(), true)
ON CONFLICT (id) DO NOTHING;

-- Organizacion
INSERT INTO organizations (id, name, created_at, updated_at)
VALUES ('org-kcd-001', 'KCD Peru 2026', NOW(), NOW())
ON CONFLICT (id) DO NOTHING;

-- Membership
INSERT INTO organization_memberships (id, org_id, user_id, role, created_at, updated_at)
VALUES ('mem-kcd-001', 'org-kcd-001', 'user-kcd-001', 'OWNER', NOW(), NOW())
ON CONFLICT (id) DO NOTHING;

-- Proyecto
INSERT INTO projects (id, name, org_id, created_at, updated_at)
VALUES ('proj-kcd-001', 'llm-observability', 'org-kcd-001', NOW(), NOW())
ON CONFLICT (id) DO NOTHING;

-- API Key para el proxy
INSERT INTO api_keys (id, public_key, hashed_secret_key, fast_hashed_secret_key, display_secret_key, note, project_id, organization_id, scope)
VALUES ('apikey-kcd-001', 'pk-lf-kcd-demo',
  '${SK_BCRYPT}',
  '${SK_FAST}',
  'sk-lf-...2026', 'Demo API Key', 'proj-kcd-001', 'org-kcd-001', 'PROJECT')
ON CONFLICT (id) DO NOTHING;
EOSQL" > /dev/null 2>&1

# Cambiar el cron de blob storage integration de cada hora a cada 5 min
# para que los traces aparezcan rapidamente en la UI
# echo -e "${YELLOW}  → Configurando flush de traces cada 5 minutos...${RESET}"
# REDIS_POD=$(kubectl get pods -n "${NAMESPACE}" -l app.kubernetes.io/name=redis -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || \
#             kubectl get pods -n "${NAMESPACE}" -l app.kubernetes.io/component=primary -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)

# if [ -n "${REDIS_POD}" ]; then
#     # Esperar a que el worker cree la key en Redis
#     for i in $(seq 1 30); do
#         REPEAT_KEY=$(kubectl exec -n "${NAMESPACE}" "${REDIS_POD}" -- redis-cli KEYS 'bull:blobstorage-integration-queue:repeat:*' 2>/dev/null | grep -v stalled | head -1)
#         if [ -n "${REPEAT_KEY}" ]; then
#             kubectl exec -n "${NAMESPACE}" "${REDIS_POD}" -- redis-cli HSET "${REPEAT_KEY}" pattern "*/5 * * * *" > /dev/null 2>&1
#             echo -e "${GREEN}  ✓ Flush de traces configurado a cada 5 minutos${RESET}"
#             break
#         fi
#         sleep 2
#     done
# fi

echo -e "${GREEN}  ✓ Datos iniciales creados en LangFuse${RESET}"
echo ""
echo -e "${YELLOW}    Credenciales UI:${RESET}"
echo -e "      Email:    ${GREEN}admin@kcd-peru.local${RESET}"
echo -e "      Password: ${GREEN}Kcd2026!demo${RESET}"
echo ""
echo -e "${YELLOW}    API Keys (usadas por el proxy):${RESET}"
echo -e "      Public:   ${GREEN}pk-lf-kcd-demo${RESET}"
echo -e "      Secret:   ${GREEN}sk-lf-kcd-demo-2026${RESET}"
