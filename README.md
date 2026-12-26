# Auditoría de presupuestos vs convenios

Proyecto de análisis de datos en salud: detección de presupuestos de prestadores para prácticas que ya están cubiertas por convenio y **no requerían autorización previa**.

Herramientas: **SQL Server** · **Power BI** · **draw.io**

> ⚠️ **Todos los datos son ficticios.** Prestadores, CUIT, afiliados, códigos de práctica y valores fueron inventados con fines de práctica y no representan a ninguna institución real.

---

## El problema

En una prepaga u obra social, los prestadores (clínicas, sanatorios, laboratorios, centros de diagnóstico) envían presupuestos cuando una práctica necesita autorización previa. Pero muchas veces mandan presupuestos de prácticas que **ya están incluidas en su convenio y no requieren autorización**.

Cada uno de esos presupuestos se recibe, se analiza y se responde igual que cualquier otro. Eso genera trabajo administrativo innecesario, demoras para el afiliado y la falta de información para saber qué prestadores lo hacen más seguido.

**Pregunta del proyecto:** ¿cuántos presupuestos se reciben por prácticas convenidas que no requerían autorización, de qué prestadores vienen y por qué monto?

---

## Estructura del repositorio

```
auditoria-de-presupuestos/
├── SQL/
│   ├── Tablas_AP.sql       → creación de la base, tablas y carga de datos
│   ├── Exploracion_AP.sql  → controles de calidad de datos
│   ├── Limpieza_AP.sql     → corrección de los errores detectados
│   └── Analisis_AP.sql     → clasificación y vista para Power BI
├── PowerBI/
│   └── AuditoriaPresupuestos.pbix
├── Diagrama/
│   ├── MR_AuditoriaPresupuestos.drawio
│   └── MR_AuditoriaPresupuestos.png
├── Capturas/
│   ├── tablero.png
│   └── presupuestos.png
└── README.md
```

---

## Modelo de datos

La base tiene **8 tablas**. Las relaciones muchos a muchos se resolvieron con tablas intermedias:

- Un convenio incluye muchas prácticas y una práctica puede estar en muchos convenios → **ConvenioPracticas** (con el valor convenido y si requiere autorización).
- Un presupuesto puede tener varias prácticas → **PresupuestoDetalle** (con la cantidad y el valor unitario presupuestado).

| Tabla | Contenido |
|---|---|
| Planes | Planes de cobertura |
| Prestadores | Clínicas, sanatorios, laboratorios y centros de diagnóstico |
| Practicas | Prácticas médicas con su código, especialidad y complejidad |
| Afiliados | Afiliados y su plan |
| Convenios | Convenios de cada prestador, con vigencia y estado |
| ConvenioPracticas | Prácticas incluidas en cada convenio |
| Presupuestos | Presupuestos recibidos de los prestadores |
| PresupuestoDetalle | Prácticas incluidas en cada presupuesto |

![Modelo relacional](Diagrama/MR_AuditoriaPresupuestos.drawio.png)

---

## Proceso

### 1. Creación y carga de datos (`Tablas_AP.sql`)
Crea la base `AuditoriaPresupuestos`, las 8 tablas con sus claves primarias y foráneas, y carga los datos de ejemplo.

Los datos incluyen **errores intencionales** para simular una base real: duplicados, valores nulos, formatos inconsistentes y fechas imposibles.

### 2. Exploración y calidad de datos (`Exploracion_AP.sql`)
**47 controles** organizados por tabla. Este script no modifica ningún dato. Cada control tiene un código (P1, AF2, PS5, etc.) y documenta:

- **Qué reviso:** el control que se hace.
- **Hallazgo:** lo que se encontró.
- **Acción:** qué se va a hacer al respecto.

Algunos ejemplos de lo que se detectó:
- Un prestador cargado dos veces, con el mismo CUIT escrito en distinto formato.
- Una práctica duplicada con el código mal cargado (`img002 ` en vez de `IMG002`).
- Fechas de alta y de recepción posteriores a la fecha actual.
- Valores escritos de distintas formas (`Clinica` / `Clínica`, `Lanus` / `Lanús`).
- Un convenio con fecha de fin anterior a la de inicio.
- Un presupuesto sin ninguna práctica en el detalle.

### 3. Limpieza (`Limpieza_AP.sql`)
Corrige los errores detectados en **33 transacciones**. Cada corrección indica el código del hallazgo que resuelve, y se revisa con un `SELECT` antes de confirmar con `COMMIT` o deshacer con `ROLLBACK`.

El orden de ejecución respeta las claves foráneas, de menor a mayor riesgo:
1. Normalización de formatos
2. Completado y corrección de datos faltantes
3. Reasignación de referencias (los registros que apuntaban a un duplicado pasan al registro correcto)
4. Eliminación de duplicados

### 4. Análisis (`Analisis_AP.sql`)
La consulta se construye paso a paso y termina en la vista **`vw_AnalisisPresupuestos`**, que es el origen de datos del tablero de Power BI.

Por cada práctica presupuestada, se busca el **convenio vigente del prestador a la fecha de recepción** del presupuesto y se clasifica con un `CASE`:

| Categoría | Condición |
|---|---|
| Sin convenio vigente | El prestador no tenía convenio vigente a esa fecha |
| Práctica no convenida | Hay convenio, pero la práctica no está incluida |
| **No requería autorización** | La práctica está en el convenio y no requiere autorización |
| Requiere autorización | La práctica está en el convenio y requiere autorización |

La vista también calcula la **diferencia** entre el valor presupuestado y el convenido, y el **monto total** de cada línea (cantidad × valor unitario).

---

## Resultados

Se analizaron **38 presupuestos** con **53 prácticas** de **9 prestadores**, recibidos entre noviembre de 2025 y octubre de 2026.

| Categoría | Prácticas | % | Monto |
|---|---:|---:|---:|
| **No requería autorización** | **33** | **62%** | **$743.500** |
| Sin convenio vigente | 9 | 17% | $134.700 |
| Requiere autorización | 8 | 15% | $1.177.000 |
| Práctica no convenida | 3 | 6% | $224.000 |
| **Total** | **53** | **100%** | **$2.279.200** |

**Hallazgos principales:**
- **6 de cada 10 prácticas presupuestadas no necesitaban presupuesto**: estaban convenidas y no requerían autorización. Aparecen en 23 de los 38 presupuestos.
- **Clínica Puerto Austral** concentra el mayor monto detectado: **$323.500** (44% del total). La mayor parte ($257.000) corresponde a sesiones de kinesiología.
- **Sanatorio Las Glicinas** es el prestador con más prácticas detectadas: **15**, en 10 presupuestos distintos.
- La práctica con mayor monto es la **sesión de kinesiología** ($299.500), seguida por la **ecografía abdominal** ($178.000).
- En 30 de las 33 prácticas detectadas, el valor presupuestado coincide con el convenido. Es decir, el problema no es el precio sino el **circuito administrativo**: se está pidiendo autorización para algo que no la necesita.

---

## Dashboard

El tablero de Power BI tiene dos páginas.

**Tablero:** indicadores generales (presupuestos analizados, prácticas detectadas, monto y porcentaje), prácticas por prestador, distribución del monto por prestador y las 5 prácticas con mayor monto. Se puede filtrar por prestador y por período (año y mes).

![Página Tablero](Capturas/tablero.png)

**Presupuestos:** detalle de cada práctica que no requería autorización, con el valor presupuestado, el convenido y la diferencia. Desde el Tablero se llega con **clic derecho en un prestador → Obtener detalles**, y vuelve con el botón *Volver al Tablero*.

![Página Presupuestos](Capturas/presupuestos.png)

---

## Cómo reproducirlo

1. Instalar **SQL Server** (2017 o superior; el proyecto se hizo en SQL Server 2025) y **SQL Server Management Studio**.
2. Ejecutar los scripts de la carpeta `SQL` en este orden (en GitHub aparecen ordenados alfabéticamente, no en el orden de ejecución):
   - `Tablas_AP.sql`: completo.
   - `Exploracion_AP.sql`: opcional, solo consulta.
   - `Limpieza_AP.sql`: completo, una sola vez.
   - `Analisis_AP.sql`: el bloque `CREATE OR ALTER VIEW` se ejecuta solo, seleccionando únicamente ese bloque.
3. Verificar que `SELECT * FROM vw_AnalisisPresupuestos` devuelva **53 filas**.
4. Abrir `PowerBI/AuditoriaPresupuestos.pbix` y, si hace falta, cambiar el servidor en **Transformar datos → Configuración de origen de datos** (por ejemplo, a `localhost`).

---

## Limitaciones y mejoras posibles

- **Un solo plan por afiliado.** En la realidad, un afiliado puede tener adicionales sumados a su plan base (por ejemplo, un plan odontológico, que en algunos planes viene incluido y en otros es opcional). Se podría modelar con tablas `Adicionales`, `PlanAdicionales` y `AfiliadoAdicionales`.
- **Claves foráneas que aceptan NULL.** Permiten cargar registros sin su relación (por ejemplo, un afiliado sin plan). Después de la limpieza, convendría pasarlas a `NOT NULL`.
- **Sin fecha de baja.** Afiliados y prestadores solo indican si están activos, así que no se puede saber si estaban activos cuando se recibió un presupuesto. Se podría agregar una columna `fecha_baja`.
- **Sin control de cambios.** Las restricciones aseguran datos válidos, pero no evitan cambios incorrectos con valores válidos. A futuro: roles y permisos, y auditoría de cambios en tablas sensibles como `Convenios`.
- **Nombres de prestadores.** La versión corta de los nombres (sin "S.A." ni "S.R.L.") se armó con una columna calculada en Power BI. Lo ideal sería guardarla en la base, por ejemplo en una columna `nombre_fantasia`.
- **Presupuesto sin detalle.** Un presupuesto no tiene prácticas cargadas; quedó excluido del análisis hasta contar con esa información.

---

## Autora

**Guadalupe Ledesma** · [LinkedIn](https://www.linkedin.com/in/guadalupe-denise-ledesma-077694259)
