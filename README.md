# JASS-Cloro-CPS

Sistema ciberfísico (CPS) para el monitoreo y control automático de la cloración del agua potable en el reservorio de una JASS rural (Cajamarca). Un nodo de borde con ESP32 mide nivel, cloro residual, turbidez, caudal, temperatura y pH, ajusta la dosis en lazo cerrado local y envía la telemetría por LoRa a una plataforma central de monitoreo y alertas.

Proyecto Integrador del curso **Sistemas Complejos** (UNC, 2026-II). La arquitectura se modela en **SysML v2** con VS Code + Syside, en 7 subsistemas (6 operativos y uno de analítica IA opcional `[0..1]`).

## Estructura

| Carpeta | Contenido |
|---|---|
| `docs/` | Informes técnicos y diagramas |
| `model/` | Modelo SysML v2 (`jass_cloro_cps.sysml`) |
| `firmware/` | Código del ESP32 y simulación en Wokwi |
| `cloud/` | Backend, base de datos y dashboard |

## Equipo

| Rol | Integrante |
|---|---|
| Líder de Sistemas y Requisitos | Brayam Esmith Alfaro Urtecho |
| Hardware y Borde (Edge) | Huamán Espinoza, Jackeline Lisset |
| Redes, IoT y Persistencia | Infante Chacon, Alexander |
| Visualización, Verificación e IA | Vásquez Acosta, Evelin Yudith|
