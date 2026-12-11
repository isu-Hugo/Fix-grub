# fix_grub.sh

Exemplo de referência para proteger o GRUB com senha (PBKDF2) em Linux Mint / Ubuntu,
mantendo o boot normal sem senha.

## O que faz

- Define um superusuário do GRUB com senha armazenada apenas como hash PBKDF2.
- Exige autenticação para editar entradas (`e`), usar a linha de comando (`c`) e abrir "Advanced options".
- Mantém o boot padrão sem senha (`--unrestricted`).
- Desabilita a geração das entradas de recovery.
- Faz backup antes de alterar e reverte automaticamente se a verificação final falhar.

## Uso

```bash
# 1. Gerar o hash (uma vez, em máquina de confiança)
grub-mkpasswd-pbkdf2

# 2. Aplicar
sudo ./fix_grub.sh 'grub.pbkdf2.sha512.10000.<salt>.<hash>'
```

## Observações

- Testado apenas em VM: Linux Mint 22.3, UEFI, GRUB 2.12.
- Exemplo para estudo; valide em ambiente de teste antes de qualquer uso real.
- Proteção do GRUB não substitui senha de firmware (UEFI/BIOS), boot por USB desabilitado e criptografia de disco.
- Atualizações do pacote GRUB podem sobrescrever `/etc/grub.d/10_linux`; reaplique ou audite periodicamente.
