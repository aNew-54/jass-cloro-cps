package JASS_Cloro_CPS {
    doc /* Modelo SysML v2 del proyecto JASS-Cloro-CPS: cloracion automatizada de agua potable rural (Cajamarca).
     * Version LAB02 simplificada: describe la estructura del sistema (7 subsistemas y energia),
     * sus conexiones, el contexto (caja negra), el Sistema de Sistemas distrital y los requisitos.
     * No incluye maquinas de estados (tema posterior del curso).
     * Orden: datos -> puertos -> subsistemas -> arquitectura -> contexto -> SoS -> requisitos -> vistas.
     */
    private import ScalarValues::*;

    // =====================================================================
    // 1. DATOS QUE CIRCULAN POR EL SISTEMA
    // =====================================================================
    package Datos {
        private import ScalarValues::*;

        // Flujos fisicos
        item def AguaCruda {
            doc /* Agua que llega de la captacion (manantial o quebrada). */
            attribute caudalLs : Real;
        }
        item def AguaTratada { doc /* Agua clorada que sale del reservorio hacia la red. */ }
        item def AguaTurbia { doc /* Agua desviada al canal de purga cuando la turbidez es alta. */ }
        item def SolucionCloro { doc /* Solucion de hipoclorito que entrega el hipoclorador. */ }
        item def EnergiaSolar { doc /* Radiacion solar que capta el panel. */ }
        item def EnergiaElectrica {
            attribute tensionV : Real;
            attribute potenciaW : Real;
        }

        // Datos
        item def Lectura {
            doc /* Las seis variables medidas en el reservorio, con su hora. */
            attribute nivelPct : Real;
            attribute cloroMgL : Real;
            attribute turbidezNTU : Real;
            attribute caudalLs : Real;
            attribute temperaturaC : Real;
            attribute pH : Real;
            attribute marcaTiempo : String;
        }
        item def OrdenActuador {
            attribute aperturaValvulaPct : Real;
            attribute cerrarCompuerta : Boolean;
        }
        item def Alerta {
            attribute tipo : String;      // cloro fuera de rango, turbidez alta, nivel bajo, pH fuera de rango
            attribute mensaje : String;
        }
        item def Trama {
            doc /* Mensaje JSON que el nodo envia por MQTT: node_id, hora, seis variables, apertura de valvula y estado. */
            attribute nodeId : String;
            item lectura : Lectura;
        }
        item def Reporte { doc /* Reporte de cumplimiento de cloro para la ATM y el Centro de Salud. */ }
        item def Pronostico { doc /* Demanda de agua por hora y anomalias (fugas, turbidez por lluvias). */ }
    }

    // =====================================================================
    // 2. PUERTOS (por donde entra o sale cada flujo)
    // =====================================================================
    package Puertos {
        private import Datos::*;

        port def PuertoAguaCruda { in item agua : AguaCruda; }
        port def PuertoAguaTratada { out item agua : AguaTratada; }
        port def PuertoAguaTurbia { out item agua : AguaTurbia; }
        port def PuertoSolucion { in item solucion : SolucionCloro; }
        port def PuertoSol { in item energia : EnergiaSolar; }
        port def PuertoEnergia { out item energia : EnergiaElectrica; }
        port def PuertoLectura { out item lectura : Lectura; }
        port def PuertoOrden { out item orden : OrdenActuador; }
        port def PuertoAlerta { out item alerta : Alerta; }
        port def PuertoTrama { out item trama : Trama; }
        port def PuertoReporte { out item reporte : Reporte; }
        port def PuertoPronostico { out item pronostico : Pronostico; }
    }

}