# Funcionamiento y guía técnica

## Arquitectura y datos

La actividad Android `src/Main.java` carga `assets/index.html` en un WebView. La interfaz, los formularios y las operaciones están en JavaScript y CSS. El estado completo se guarda como JSON en la clave `saldo-v1` de `localStorage`. Contiene los libros y el identificador del libro activo. Cada libro contiene cuentas, movimientos, catálogos, presupuestos, metas, recurrencias y recordatorios.

Las modificaciones pasan por `mutate`, que conserva una copia del estado, ejecuta el cambio y lo guarda. Si ocurre un error, restaura la copia en memoria. Desinstalar la aplicación elimina los datos locales. Desde **Organizar → Archivos** se puede guardar una copia JSON y restaurarla mediante el selector de Android.

## Navegación y operaciones

| Entrada | Uso y efecto |
| --- | --- |
| Movimientos | El período filtra la actividad. Gasto e ingreso solicitan categoría, cuenta, fecha e importe y admiten nota, miembro, etiqueta y comprobante. La calculadora acepta operaciones aritméticas. |
| Transferencia | Seleccioná cuenta de origen y destino, fecha e importe. La cuenta de origen disminuye y la de destino aumenta por el importe convertido. La comisión opcional se registra como gasto independiente en la cuenta de origen. |
| Cuentas | Permite crear y editar cuentas, consultar saldo y patrimonio y registrar pagos de cuentas por pagar o cobros de cuentas por cobrar. Las cuentas pueden incluirse o excluirse del patrimonio. |
| Reportes | Muestra ingresos y gastos por categoría, cuenta, miembro o etiqueta, con filtros de fechas y cuenta. También presenta evolución del patrimonio. |
| Organizar → Libros | Crea y selecciona libros independientes. |
| Organizar → Presupuestos | Configura límite, fechas, filtro de categoría, repetición semanal o mensual y acumulación opcional. Muestra gasto y disponible. |
| Organizar → Metas | Configura una meta vinculada a una cuenta de destino. Los aportes son transferencias identificadas con la meta. |
| Organizar → Recurrencias | Programa movimientos diarios, semanales o mensuales. Los vencidos se generan cuando la aplicación procesa el libro. |
| Organizar → Categorías, Miembros y Etiquetas | Agrega valores a los catálogos del libro activo. |
| Organizar → Recordatorios | Crea avisos locales únicos, diarios o semanales. Android puede solicitar permiso para mostrar notificaciones. |
| Organizar → Proyección | Calcula una estimación lineal a 30, 60 y 90 días con el flujo de los últimos 30 días. |
| Organizar → Archivos | Exporta o importa el CSV propio, guarda o restaura una copia JSON y permite configurar el bloqueo del dispositivo para la aplicación. |

## Reglas financieras

`assets/model.js` implementa la lógica. Un saldo parte del saldo inicial de la cuenta y aplica movimientos hasta la fecha consultada. Los ingresos aumentan la cuenta, los gastos y transferencias la reducen, y las transferencias acreditan el importe recibido en el destino.

Cada movimiento conserva la tasa utilizada. Una transferencia convierte el importe mediante `importe × tasa de origen / tasa de destino`, redondeado a dos decimales. El patrimonio suma las cuentas incluidas convertidas con sus tasas actuales y separa los saldos negativos como deuda. Los reportes de ingresos y gastos usan la tasa guardada en cada movimiento. Por eso corresponde revisar cuidadosamente el comportamiento histórico cuando cambien las tasas.

Una comisión agregada al guardar una transferencia crea un gasto separado. Editar o borrar la transferencia no elimina ese gasto. Las transferencias no se suman como ingreso ni gasto en el resumen del período.

## Archivos principales

- `assets/model.js` contiene libros, importes, saldos, movimientos, recurrencias y lectura CSV.
- `assets/app.js` administra el estado, navegación, formularios, reportes y acciones.
- `assets/movimiento.js` conecta las pestañas, categorías y calculadora del formulario.
- `assets/periodos.js` calcula períodos de presupuestos.
- `assets/organizar.js` implementa recordatorios, proyección y vista previa CSV.
- `assets/copia.js` valida la estructura y referencias de las copias antes de restaurarlas.
- `src/Main.java` conecta el WebView con el selector de archivos y Android. `src/Aviso.java` programa notificaciones y `src/Bloqueo.java` usa la autenticación del dispositivo.
- `pruebas.cjs` ejecuta pruebas de lógica con Node.js. `Compilar.ps1` genera y firma un APK de laboratorio.

La compilación, instalación y ejecución de pruebas se explican en [README.md](README.md). El [estado del proyecto](ESTADO.md) reúne las pruebas realizadas y el trabajo pendiente.
