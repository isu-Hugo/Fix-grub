#!/usr/bin/env bash
#
# fix_grub.sh - Exemplo de referência: protege o GRUB com senha (PBKDF2).
#
# Resultado:
#   - Boot normal continua sem senha.
#   - Editar entradas (e), linha de comando (c) e "Advanced options" exigem senha.
#   - Entradas de recuperação (recovery mode) deixam de ser geradas.
#
# Testado apenas em VM (Linux Mint 22.3, UEFI, GRUB 2.12).
# Valide em ambiente de teste antes de qualquer uso real.
#
# Uso:
#   1. Gere o hash UMA vez, em máquina de confiança:  grub-mkpasswd-pbkdf2
#   2. Execute:  sudo ./fix_grub.sh 'grub.pbkdf2.sha512.10000.<salt>.<hash>'
#
# Opcional: GRUB_SUPERUSER=nome (padrão: admin)

set -euo pipefail
umask 077

HASH="${1:-}"
SUPERUSER="${GRUB_SUPERUSER:-admin}"
CFG="/boot/grub/grub.cfg"
BK="/var/backups/fix_grub_$(date +%Y%m%d%H%M%S)"

[ "$(id -u)" -eq 0 ] || { echo "Execute como root (sudo)." >&2; exit 1; }
[[ "$HASH" =~ ^grub\.pbkdf2\.sha512\.[0-9]+\.[0-9A-Fa-f]+\.[0-9A-Fa-f]+$ ]] \
  || { echo "Uso: sudo $0 'grub.pbkdf2.sha512.10000.<salt>.<hash>'" >&2; exit 1; }

# Backup (para reverter caso algo dê errado)
mkdir -p "$BK"
cp -a /etc/default/grub /etc/grub.d/10_linux "$BK"/

rollback() {
  cp -a "$BK/grub" /etc/default/grub
  cp -a "$BK/10_linux" /etc/grub.d/10_linux
  rm -f /etc/grub.d/01_password
  update-grub
  echo "Falha na verificação. Configuração anterior restaurada ($BK)." >&2
  exit 1
}

# 1) Define o superusuário e o hash (nunca a senha em texto puro)
cat > /etc/grub.d/01_password <<EOF
#!/bin/sh
cat <<'GRUBEOF'
set superusers="${SUPERUSER}"
password_pbkdf2 ${SUPERUSER} ${HASH}
GRUBEOF
EOF
chmod 700 /etc/grub.d/01_password

# 2) Mantém o boot normal livre de senha (--unrestricted nas entradas do kernel)
if ! grep -q -- '--unrestricted' /etc/grub.d/10_linux; then
  sed -i 's|^CLASS="\([^"]*\)"|CLASS="\1 --unrestricted"|' /etc/grub.d/10_linux
fi

# 3) Desabilita as entradas de recovery
if grep -qE '^[[:space:]]*#?[[:space:]]*GRUB_DISABLE_RECOVERY=' /etc/default/grub; then
  sed -i -E 's|^[[:space:]]*#?[[:space:]]*GRUB_DISABLE_RECOVERY=.*|GRUB_DISABLE_RECOVERY="true"|' /etc/default/grub
else
  echo 'GRUB_DISABLE_RECOVERY="true"' >> /etc/default/grub
fi

# 4) Gera o grub.cfg
update-grub
chmod 400 "$CFG"

# 5) Verifica: senha definida, sem recovery, boot normal ainda sem senha
if ! grep -q '^password_pbkdf2 ' "$CFG" \
   || grep -q 'recovery mode' "$CFG" \
   || ! grep -E '^menuentry .*gnulinux-simple' "$CFG" | grep -q -- '--unrestricted'; then
  rollback
fi

echo "OK: GRUB protegido. Reinicie e teste: 'e' no menu deve pedir usuário e senha."
