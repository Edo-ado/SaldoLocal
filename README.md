# Saldo Local · punto de reanudación

**Actualizado el 20 de noviembre de 2026.** El emulador abrió con los datos conservados. Saldo Local quedó instalada con la corrección del selector de archivos y con el libro original restaurado.

## Intercambio de archivos probado en Android

- Se exportó el CSV de noviembre desde Organizar → Archivos. Contenía Alimentación por ₡1.000, la transferencia por ₡10.000 y Comisión por ₡500. [Archivo generado](../Evidencia/movimientos-base.csv)
- El selector inicialmente deshabilitaba el propio CSV al filtrar por tipo MIME. Se corrigió la selección para los documentos de datos. La app valida el contenido antes de importarlo.
- Se creó EnsayoCSV con Banco ₡30.000 y Efectivo ₡5.000. Tras confirmar la vista previa de tres movimientos, las cuentas quedaron en ₡18.500 y ₡15.000 respectivamente. [Captura](../Evidencia/importacion-csv.png)
- Se restauró la copia JSON anterior al ensayo y se volvió a exportar. Los dos archivos fueron idénticos byte por byte según SHA-256. El libro activo volvió a ser Mi libro. [Copia de prueba](../Evidencia/saldo-local-base.json) · [Captura](../Evidencia/restauracion-json.png)

## Próximo punto de trabajo

Abrir el [emulador](../Abrir-Emulador.cmd) para continuar la comparación del comportamiento de los reportes históricos al cambiar la tasa de una moneda y las opciones avanzadas de presupuestos. La importación probada corresponde al esquema CSV propio de Saldo Local. Money+ muestra un esquema distinto en su vista previa.

## Qué quedó comprobado

- **Money+ 6.9.0** conservó el gasto en modo avión al repetir el arranque. Al editar o borrar la transferencia, la comisión siguió como gasto independiente. El detalle por pantalla y los saldos están en el [registro del laboratorio](../Registro-MoneyPlus.md).
- **Saldo Local 1.0** reprodujo Banco ₡18.500 y Efectivo ₡15.000 tras la transferencia y conservó los tres movimientos después del cierre forzado en modo avión. Las [capturas del emulador](../Evidencia/) documentan las pruebas.
- Las pruebas de lógica pasaron para las operaciones contables, el cálculo de importes, los tipos de cambio, las recurrencias, el lector CSV y la validación de copias. La prueba completa con el selector de archivos de Android pasó el 20 de noviembre.

## Código y compilación

El [APK guardado](SaldoLocal.apk) corresponde al paquete `cr.lab.saldolocal`. Su SHA-256 al pausar es `2F9935C0E911B993AEA610671E96E061ABA71A914B0E8D81276F3131814CF51F`. La lógica e interfaz están en [assets](assets/) y la integración Android en [src](src/).

Desde esta carpeta, `node pruebas.cjs` ejecuta las [pruebas](pruebas.cjs) y `.\Compilar.ps1` genera y verifica el APK con las herramientas instaladas en Windows. La clave de firma de laboratorio está en `build/laboratorio.jks` y permite instalar futuras actualizaciones sobre la aplicación actual.





