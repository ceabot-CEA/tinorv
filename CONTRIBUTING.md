# Contributing to TinoRV

¡Gracias por tu interés en contribuir!

## Cómo contribuir

1. **Fork** el repositorio
2. Crea una **branch** para tu feature/fix: `git checkout -b feature/mi-feature`
3. **Commit** con mensajes descriptivos
4. **Push** a tu fork: `git push origin feature/mi-feature`
5. Abre un **Pull Request**

## Reglas

- Cada módulo en su propio archivo `.v`
- Los tests van en `test/` con sufijo `_tb.v`
- Verificar que la simulación pase antes de commitear: `make sim`
- Verificar que la síntesis compile: `make synth`
- Seguir el estilo de código existente (indentación, nombres en snake_case)

## Setup del entorno

```bash
# Instalar apio y toolchain
pip install apio
apio install oss-cad-suite

# O usar apio directamente
apio sim    # Simular
apio build  # Sintetizar
apio upload # Flashear
```

## Reportar bugs

Abrí un [Issue](../../issues) con:
- Versión de herramienta (Yosys, nextpnr, iverilog)
- Comando que falló
- Output completo del error