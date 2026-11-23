# Plan de migración a Flutter

La migración conservará la aplicación actual como referencia y avanzará por etapas. El objetivo es una versión Android en Flutter con paridad funcional, estructura mantenible y migración comprobada de datos. Las tareas están registradas como épicas y subissues en GitHub.

## Arquitectura objetivo

Organizar por funcionalidades (`movimientos`, `cuentas`, `libros`, `reportes`, `presupuestos`, `metas` y `archivos`), con presentación, aplicación, dominio y datos según su necesidad. Mantener reglas financieras independientes de Flutter y Android. La presentación gestiona estado y eventos, aplicación coordina operaciones, dominio valida reglas y datos implementa persistencia y servicios de plataforma.

Las dependencias apuntan hacia reglas y contratos internos. Los repositorios exponen operaciones y realizan escrituras atómicas cuando un movimiento afecta varios registros. Elegir persistencia local y dependencias durante la etapa de arquitectura, documentando criterios, versiones y migraciones. No comprometer claves ni datos personales.

## Secuencia y criterios transversales

1. **Preparación y referencia**. Inventariar comportamiento, fijar entorno Flutter y crear la base del proyecto.
2. **Arquitectura y datos**. Definir capas, modelo y persistencia con estrategia de migración versionada.
3. **Núcleo financiero**. Implementar libros, cuentas, movimientos, comisión, conversión y persistencia.
4. **Interfaz e identidad**. Diseñar una identidad propia y reconstruir navegación y formularios accesibles.
5. **Funciones avanzadas**. Migrar reportes, presupuestos, metas, recurrencias y recordatorios.
6. **Archivos e integración**. Compatibilidad con copias y CSV, comprobantes, bloqueo y migración del WebView.
7. **Validación y entrega**. Comparar resultados, probar actualización y documentar compilación y colaboración.

## Épicas en GitHub

- [01 Preparación y línea base](https://github.com/Edo-ado/SaldoLocal/issues/1)
- [02 Arquitectura y persistencia](https://github.com/Edo-ado/SaldoLocal/issues/5)
- [03 Núcleo financiero](https://github.com/Edo-ado/SaldoLocal/issues/9)
- [04 Interfaz e identidad](https://github.com/Edo-ado/SaldoLocal/issues/13)
- [05 Funciones avanzadas](https://github.com/Edo-ado/SaldoLocal/issues/17)
- [06 Compatibilidad e integración Android](https://github.com/Edo-ado/SaldoLocal/issues/21)
- [07 Validación y entrega](https://github.com/Edo-ado/SaldoLocal/issues/25)

Cada subissue debe especificar límites, archivos de referencia, dependencias, pruebas y resultados. La implementación debe actualizar documentación y comentarios pertinentes. Ejecutar pruebas automatizadas y análisis estático, además de registrar las pruebas manuales aplicables. Utilizar datos ficticios y evitar registrar información sensible.

## Contratos y riesgos

- Mantener el ejemplo de Banco ₡29.000 y Efectivo ₡5.000. Una transferencia de ₡10.000 con comisión de ₡500 deja ₡18.500 y ₡15.000. La comisión es un gasto independiente que permanece al editar o borrar la transferencia.
- Verificar tasas guardadas en movimientos, tasa actual para patrimonio, redondeos, fechas y recurrencias. Documentar cualquier diferencia antes de cambiar el comportamiento.
- La versión WebView guardaba JSON en `localStorage` del WebView bajo `saldo-v1`. Diseñar una migración verificable, repetible y recuperable, compatible con datos existentes y copias JSON. La ruta concreta de extracción debe demostrarse en Android.
- Para instalar como actualización, preservar `cr.lab.saldolocal`, verificar certificado y código de versión. La clave actual es de laboratorio. La estrategia de distribución requiere una decisión separada.
- El proyecto es privado y aún carece de licencia de código abierto. Elegir licencia y visibilidad requiere decisión del titular.

La [matriz de paridad](MATRIZ-PARIDAD.md) registra los flujos y la evidencia de la aplicación Android de referencia.

La [guía de Flutter](flutter_app/README.md) contiene la instalación y el estado de la entrega. El código de la app anterior queda en el [commit de referencia](https://github.com/Edo-ado/SaldoLocal/tree/1cabf226d9bb224b6dc6f13b3300f9374f5d31ee).
