# Matriz de paridad y entrega de Saldo Local

Validación de Flutter **1.0.0**, código Android **3**, para los issues [#26](https://github.com/Edo-ado/SaldoLocal/issues/26), [#27](https://github.com/Edo-ado/SaldoLocal/issues/27) y [#28](https://github.com/Edo-ado/SaldoLocal/issues/28). Se usaron datos ficticios. La línea base, sus pasos y la app WebView se pueden consultar en el [commit histórico](https://github.com/Edo-ado/SaldoLocal/tree/1cabf226d9bb224b6dc6f13b3300f9374f5d31ee).

## Resultados por flujo

| Flujo | Verificación | Resultado |
| --- | --- | --- |
| Libros y cuentas | Flutter con SQLite, prueba de widgets y actualización Android. | El libro activo y sus cuentas se conservan. Se verificaron aislamiento, saldos iniciales, alcance por fecha e inclusión en patrimonio. |
| Catálogos | Flutter con SQLite y Android. | Las categorías y miembros son propios de cada libro. Guardar un movimiento incorpora su etiqueta al mismo libro. Se rechazaron nombres duplicados y vacíos. También se agregó una categoría desde la pantalla de Android. |
| Movimientos y comisión | JavaScript, Flutter con SQLite, widgets y saldos Android antes y después de actualizar. | Banco ₡29.000 y Efectivo ₡5.000 quedan en ₡18.500 y ₡15.000 tras transferir ₡10.000 con comisión de ₡500. Editar y borrar conserva la comisión. Ingresos y gastos se pueden editar y borrar. |
| Préstamos | JavaScript y Flutter con SQLite. | Pago y cobro transfieren el importe entre cuentas y se reflejan en saldo, deuda y patrimonio. |
| Búsqueda y período | Flutter automatizado. | Busca por origen y destino, tipo, categoría, miembro, etiqueta y nota. El período filtra la lista y sus totales. Buscar dentro del período afecta la lista. |
| Importes y tasas | Comparación directa con JavaScript y pruebas SQLite. | Coincidieron las expresiones, la conversión y el redondeo de los casos verificados. Las tasas vigentes cambian patrimonio. Las tasas históricas permanecen en movimientos aun al editar cuando sigue siendo la misma cuenta. |
| Reportes | JavaScript, Flutter y Android. | Mes, rango, cuenta y las cuatro agrupaciones aplican tasas históricas a ingresos y gastos. La evolución usa patrimonio del libro completo con tasas vigentes. |
| Presupuestos | JavaScript y Flutter. | Fechas fijas y ciclos semanales y mensuales. Se compararon límites inclusivos, exclusión por categoría, acumulación y arrastre de exceso. |
| Metas | Flutter con SQLite. | Los aportes en otra moneda actualizan ambos saldos. Si se elimina el aporte se retira del progreso y la comisión sigue registrada. |
| Proyección | Flutter automatizado y Android. | El flujo neto considera 30 fechas inclusivas y se extrapola a 30, 60 y 90 días. Las pruebas cubrieron flujo positivo, negativo y cero. En Android, la proyección a 90 días dio ₡29.000 para el libro de prueba antes de registrar el gasto sin red. |
| Recurrencias | JavaScript y Flutter con SQLite. | Se comprobó el ancla mensual al pasar por febrero y la reanudación sin duplicados. Un fallo revierte conjuntamente movimientos y fecha siguiente. Detener conserva lo registrado. |
| Recordatorios | Flutter con SQLite y Android 15 durante la épica #17. | Se verificaron una entrega real y la reprogramación por Android tras reiniciar el emulador. |
| CSV | JavaScript, Flutter con SQLite y Android. | Se comprobaron plantilla, filtros de mes, importe base histórico, miembro y categoría. Importar conserva notas con comas y saltos de línea y revierte un lote con cuenta ausente. En el emulador se filtró la vista previa a una transferencia. |
| Copia JSON | Validación cruzada entre WebView y Flutter, Android durante la épica #21. | WebView aceptó una exportación de Flutter. Fallos de formato e integridad conservan la copia anterior. El selector permitió restaurar, cancelar y guardar en Descargas. |
| Comprobantes | Android 15 durante la épica #21. | Una imagen elegida desde el selector quedó adjunta y visible al volver a editar el movimiento. |
| Bloqueo | Android 15 durante la épica #21. | Se verificó la falta de credenciales, activación con PIN, bloqueo al volver del fondo y cancelación con contenido oculto. |
| Persistencia sin red | Línea base WebView registrada en la épica #1 y ensayo final Flutter en Android 15. | Con modo avión y Wi‑Fi apagado, se registró un gasto de ₡100 y se forzó el cierre. Al reabrir, Banco quedó en ₡18.400, Efectivo en ₡15.000 y el reporte mostró ₡1.600 de gastos. |

## Actualización y firma

- **WebView 1 → Flutter 2.** Ensayo de la épica #21, con el mismo paquete y la misma firma. La extracción de `saldo-v1` conservó 1 libro, 2 cuentas y 3 movimientos. Banco quedó en ₡18.500 y Efectivo en ₡15.000. La reapertura conservó los datos y la marca de importación.
- **Flutter 2 → Flutter 3.** Se guardó una copia JSON previa. El certificado SHA-256 del APK firmado coincidió con el de la instalación anterior. La actualización conservó el libro activo, 2 cuentas, 3 movimientos, los saldos de ₡18.500 y ₡15.000 y una sola marca de importación. Verificá el procedimiento reproducible en el [README de Flutter](flutter_app/README.md#actualizar-desde-webview-y-conservar-los-datos).
- **Recuperación.** Una prueba inyecta un error al insertar movimientos durante la importación WebView. Se revierte la escritura y queda habilitado el reintento. El siguiente intento guarda datos y marca. Repetirlo conserva una sola copia.

## Verificaciones de entrega

| Comando | Resultado |
| --- | --- |
| `dart format --output=none --set-exit-if-changed lib test` | Formato verificado. |
| `flutter analyze --no-pub` | Análisis sin hallazgos. |
| `flutter test --no-pub` | Pasaron las 28 pruebas automatizadas. |
| `node test/referencia_webview/pruebas.cjs` | Pasaron las aserciones de la línea base. |
| `flutter build apk --debug --no-pub` y `apksigner verify --print-certs` | Se compilaron los APK con identificador de desarrollo y con identificador de actualización. Se verificaron nombre de versión, código, paquete y certificado. |

Los comandos se ejecutan desde `flutter_app`. En Android, el ensayo usó el emulador aislado **SaldoIntegracion**, API 35, y la clave de laboratorio. Para validar sin conexión, activá modo avión y apagá Wi‑Fi antes de registrar un gasto. Cerrá la app, volvé a abrirla y comprobá que el saldo y el reporte incluyan el gasto.

## Diferencias y alcance

- Una instalación nueva de Flutter muestra el estado vacío hasta crear el primer libro. Para actualizar desde WebView, la prueba usa un libro existente y una copia previa.
- Flutter valida que la fecha exista en el calendario. WebView aceptaba algunos valores inválidos por su formato.
- Los reportes y CSV permiten dejar el mes vacío para consultar todos los períodos. Los importes exportados respetan las unidades originales del movimiento, mientras que el filtro de importes usa la moneda base.
- Las verificaciones manuales se concentraron en Android 15, credencial por PIN y datos ficticios. Queda pendiente comprobar biometría en hardware físico y probar otras versiones de Android.
