# Estado del proyecto

Actualizado el 20 de noviembre de 2026.

Saldo Local es una aplicación Android de finanzas personales en desarrollo. La versión de laboratorio usa el paquete `cr.lab.saldolocal` y muestra la versión 1.0. El código y el README se subieron a la rama `main` del repositorio privado de GitHub. El repositorio todavía no tiene licencia de código abierto.

## Trabajo realizado

- Se preparó el emulador dedicado MoneyPlusLab con Android 15 y se instaló Money+ 6.9.0 desde Google Play para observar sus flujos con datos ficticios.
- Se implementó Saldo Local con libros, cuentas, ingresos, gastos, transferencias, comisiones, reportes, presupuestos, metas, recurrencias, recordatorios, archivos y bloqueo opcional.
- Se rediseñaron los formularios de movimientos con categorías visuales, selectores, calculadora, opciones desplegables y una vista de origen y destino para transferencias.
- Se creó un script de compilación y pruebas de lógica, y se documentó la instalación en [README.md](README.md).

## Resultados registrados

- En Money+, con Banco en ₡29.000 y Efectivo en ₡5.000, una transferencia de ₡10.000 con cargo de ₡500 dejó Banco en ₡18.500 y Efectivo en ₡15.000. El cargo apareció como gasto separado. Al editar o borrar la transferencia, el cargo permaneció.
- En Saldo Local se registró el mismo escenario y se comprobaron los mismos saldos. También se observó que los movimientos persistieron tras el cierre forzado y la reapertura en modo avión.
- Se probó en Android la exportación CSV propia, la importación de tres movimientos en un libro de prueba y la restauración de una copia JSON anterior. También se comprobaron pagos y cobros parciales de cuentas de préstamo.
- Las pruebas automatizadas cubren movimientos, comisión, edición, borrado, tasas, calculadora, fechas, copias, CSV y libros. Se ejecutan con `node pruebas.cjs`.
- La interfaz de gasto, ingreso y transferencia se revisó en el emulador tras el rediseño. Se comprobó la calculadora y la vista previa de transferencia.

Estos resultados describen las pruebas realizadas con datos ficticios en el laboratorio, no una certificación integral para uso financiero.

## Pendientes

- Comparar el efecto de modificar tipos de cambio sobre reportes históricos y continuar la revisión de opciones avanzadas de presupuestos.
- Ampliar las pruebas manuales de todos los flujos, dispositivos, tamaños de pantalla y escenarios de error.
- Elegir una licencia y decidir cuándo hacer público el repositorio.
- Si se migra a Kotlin o Flutter, diseñar y probar la migración de datos del WebView y conservar la clave de firma para actualizaciones.

## Cómo retomar el laboratorio original

En la computadora de desarrollo, `MoneyPlusLab\Abrir-Emulador.cmd` inicia el dispositivo virtual. La aplicación Saldo Local se abre desde el menú del emulador. El emulador se cerró al pausar el trabajo. Los datos del dispositivo, el SDK, la clave de firma y el APK generado permanecen locales y no están en el repositorio.

El registro completo de la comparación con Money+ y sus capturas se encuentra fuera del repositorio, en `MoneyPlusLab\Registro-MoneyPlus.md` y `MoneyPlusLab\Evidencia`. La [guía técnica](FUNCIONAMIENTO.md) describe el código incluido en este repositorio.
