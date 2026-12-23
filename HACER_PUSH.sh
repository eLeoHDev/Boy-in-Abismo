#!/bin/bash

konsole -e bash -c '
git status .

read -p "¿Ejecutar «git push»? (S/n): " respuesta

if [[ "$respuesta" =~ ^[Ss]$ ]]; then
    git push
fi

read -p "Presioná Intro para cerrar..."

'
