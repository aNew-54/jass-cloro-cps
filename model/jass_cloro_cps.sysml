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

    // =====================================================================
    // 3. SUBSISTEMAS (descomposicion funcional)
    // =====================================================================
    package Subsistemas {
        private import ScalarValues::*;
        private import Puertos::*;

        part def Sensor {
            doc /* Elemento comun de los sensores del Subsistema 1. */
            attribute variable : String;
            attribute rango : String;
            attribute equivalenteWokwi : String;
        }

        part def SubsistemaEnergia {
            doc /* Transversal: panel solar, bateria y regulacion para el nodo de borde. */
            attribute panelW : Real = 20.0;
            attribute bateria : String = "LiFePO4 12 V 12 Ah";
            attribute consumoMaximoW : Real = 1.5;
            port sol : PuertoSol;
            port energia : PuertoEnergia;
        }

        part def S1_Adquisicion {
            doc /* Mide las seis variables cada 5 s en la entrada y el vaso del reservorio. */
            part nivel : Sensor { :>> variable = "nivel"; :>> rango = "0-100 %"; :>> equivalenteWokwi = "HC-SR04"; }
            part cloro : Sensor { :>> variable = "cloro residual libre"; :>> rango = "0-3 mg/L"; :>> equivalenteWokwi = "potenciometro"; }
            part turbidez : Sensor { :>> variable = "turbidez"; :>> rango = "0-100 NTU"; :>> equivalenteWokwi = "potenciometro"; }
            part caudal : Sensor { :>> variable = "caudal de entrada"; :>> rango = "0-10 L/s"; :>> equivalenteWokwi = "generador de pulsos"; }
            part temperatura : Sensor { :>> variable = "temperatura"; :>> rango = "0-30 C"; :>> equivalenteWokwi = "DS18B20"; }
            part ph : Sensor { :>> variable = "pH"; :>> rango = "0-14"; :>> equivalenteWokwi = "potenciometro"; }
            port aguaCruda : PuertoAguaCruda;
            port lecturas : PuertoLectura;
            port energia : ~PuertoEnergia;
        }

        part def S2_Procesamiento {
            doc /* ESP32: filtra y valida las lecturas, calcula la dosis (control PI) y decide las acciones en menos de 500 ms. */
            attribute bufferMinimoLecturas : Integer = 50;
            port lecturas : ~PuertoLectura;
            port ordenes : PuertoOrden;
            port alertas : PuertoAlerta;
            port datosLocales : PuertoLectura;
            port tramas : PuertoTrama;
            port energia : ~PuertoEnergia;
        }

        part def S3_Comunicacion {
            doc /* Envia las tramas por LoRa (Wi-Fi en Wokwi) con MQTT hacia la plataforma central. */
            port entrada : ~PuertoTrama;
            port salida : PuertoTrama;
            port energia : ~PuertoEnergia;
        }

        part def S4_Almacenamiento {
            doc /* Backend y base de datos de series de tiempo; limpia los datos y genera reportes. */
            port entrada : ~PuertoTrama;
            port historicos : PuertoLectura;
            port reportes : PuertoReporte;
            port avisos : PuertoAlerta;
        }

        part def S5_Visualizacion {
            doc /* Pantalla LCD en el reservorio y dashboard web de cumplimiento diario. */
            port local : ~PuertoLectura;
            port historicos : ~PuertoLectura;
            port pronosticos : ~PuertoPronostico;
        }

        part def S6_AlertasActuacion {
            doc /* Servomotor de la valvula del hipoclorador, servomotor de la compuerta de ingreso, baliza, buzzer y avisos remotos. */
            port ordenes : ~PuertoOrden;
            port alertas : ~PuertoAlerta;
            port solucion : PuertoSolucion;
            port aguaTurbia : PuertoAguaTurbia;
            port energia : ~PuertoEnergia;
        }

        part def S7_AnaliticaIA {
            doc /* Modulo opcional [0..1]: pronostico de demanda y deteccion de anomalias con los datos de S4. */
            port historicos : ~PuertoLectura;
            port pronosticos : PuertoPronostico;
        }
    }

    // =====================================================================
    // 4. ARQUITECTURA (caja blanca del Sistema de Interes)
    // =====================================================================
    package Arquitectura {
        private import Subsistemas::*;
        private import Puertos::*;

        part def JASSCloroCPS {
            doc /* Sistema de Interes. En el nodo de borde (reservorio): Energia, S1, S2, S3 y S6, y la pantalla LCD de S5.
             * En la plataforma central (nube): S4, el dashboard de S5 y S7. */
            part energia : SubsistemaEnergia;
            part s1 : S1_Adquisicion;
            part s2 : S2_Procesamiento;
            part s3 : S3_Comunicacion;
            part s4 : S4_Almacenamiento;
            part s5 : S5_Visualizacion;
            part s6 : S6_AlertasActuacion;
            part s7 : S7_AnaliticaIA[0..1];

            // puertos hacia el exterior (frontera)
            port aguaCruda : PuertoAguaCruda;
            port aguaTurbia : PuertoAguaTurbia;
            port solucion : PuertoSolucion;
            port sol : PuertoSol;
            port alertas : PuertoAlerta;
            port reportes : PuertoReporte;

            // lazo de control local en el nodo (no necesita internet)
            connection lecturasCada5s connect s1.lecturas to s2.lecturas;
            connection ordenesActuadores connect s2.ordenes to s6.ordenes;
            connection alarmasLocales connect s2.alertas to s6.alertas;
            connection estadoEnLCD connect s2.datosLocales to s5.local;

            // flujo de datos hacia la plataforma central
            connection tramasJSON connect s2.tramas to s3.entrada;
            connection envioMQTT connect s3.salida to s4.entrada;
            connection historicosDashboard connect s4.historicos to s5.historicos;
            connection seriesParaIA connect s4.historicos to s7.historicos;
            connection pronosticosDashboard connect s7.pronosticos to s5.pronosticos;

            // energia del panel y la bateria hacia el nodo
            connection energiaS1 connect energia.energia to s1.energia;
            connection energiaS2 connect energia.energia to s2.energia;
            connection energiaS3 connect energia.energia to s3.energia;
            connection energiaS6 connect energia.energia to s6.energia;

            // frontera del sistema: lo que entra y sale
            connect aguaCruda to s1.aguaCruda;
            connect sol to energia.sol;
            connect solucion to s6.solucion;
            connect s6.aguaTurbia to aguaTurbia;
            connect s4.reportes to reportes;
            connect s4.avisos to alertas;
        }
    }

    // =====================================================================
    // 5. CONTEXTO (caja negra) Y SISTEMA DE SISTEMAS
    // =====================================================================
    package Contexto {
        private import Arquitectura::*;
        private import Puertos::*;

        part def FuenteCaptacion { port salida : ~PuertoAguaCruda; }
        part def ReservorioEHipoclorador {
            doc /* Infraestructura existente de la JASS sobre la que actua el sistema. */
            port solucion : ~PuertoSolucion;
            port purga : ~PuertoAguaTurbia;
        }
        part def Sol { port radiacion : ~PuertoSol; }
        part def OperadorJASS { port avisos : ~PuertoAlerta; }
        part def UsuariosCaserio;
        part def MunicipalidadATM { port reportes : ~PuertoReporte; }
        part def CentroDeSalud { port avisos : ~PuertoAlerta; port reportes : ~PuertoReporte; }

        part contextoJASS {
            doc /* Vista de caja negra: el sistema como una sola parte y lo que intercambia con su entorno. */
            part sistema : JASSCloroCPS;
            part captacion : FuenteCaptacion;
            part reservorio : ReservorioEHipoclorador;
            part sol : Sol;
            part operador : OperadorJASS;
            part usuarios : UsuariosCaserio;
            part atm : MunicipalidadATM;
            part salud : CentroDeSalud;

            connect captacion.salida to sistema.aguaCruda;
            connect reservorio.solucion to sistema.solucion;
            connect sistema.aguaTurbia to reservorio.purga;
            connect sol.radiacion to sistema.sol;
            connect sistema.alertas to operador.avisos;
            connect sistema.alertas to salud.avisos;
            connect sistema.reportes to atm.reportes;
            connect sistema.reportes to salud.reportes;
        }

        part sosDistrital {
            doc /* Sistema de Sistemas: varias estaciones, cada una autonoma en su caserio, reportan a nivel distrital. */
            part estaciones : JASSCloroCPS[1..*];
            part atm : MunicipalidadATM;
            part salud : CentroDeSalud;
            connect estaciones.reportes to atm.reportes;
            connect estaciones.reportes to salud.reportes;
            connect estaciones.alertas to salud.avisos;
        }
    }

    // =====================================================================
    // 6. REQUISITOS
    // =====================================================================
    package Requisitos {
        requirement def RF01_Adquisicion { doc /* Medir nivel, cloro, turbidez, caudal, temperatura y pH cada 5.0 s +/- 0.1 s. */ }
        requirement def RF02_Procesamiento { doc /* Filtrar, validar y calcular la dosis de cloro en un ciclo de 50 ms o menos. */ }
        requirement def RF03_Dosificacion { doc /* Mantener el cloro residual libre entre 0.5 y 1.0 mg/L con caudal de 0 a 10 L/s. */ }
        requirement def RF04_RespuestaLocal { doc /* Cerrar la compuerta con turbidez > 5 NTU y activar baliza y buzzer en menos de 500 ms. */ }
        requirement def RF05_Notificacion { doc /* Enviar la alerta remota al operador y al Centro de Salud en 2 s o menos. */ }
        requirement def RF06_Buffer { doc /* Guardar al menos 50 lecturas sin red y enviarlas en orden al reconectar. */ }
        requirement def RF07_Historico { doc /* Guardar el historico con hora ISO 8601 y exportar reportes para la ATM. */ }
        requirement def RF08_Visualizacion { doc /* Mostrar el estado en la LCD cada 5 s y en el dashboard web; interfaz lista para IA. */ }
        requirement def RNF01_Consumo { doc /* Consumo promedio del nodo de 1.5 W o menos. */ }
        requirement def RNF02_Autonomia { doc /* Al menos 3 dias sin sol. */ }
        requirement def RNF03_CalidadDatos { doc /* Series completas >= 98 %, sin duplicados, hora ISO 8601. */ }
        requirement def RNF04_Escalabilidad { doc /* Al menos 30 estaciones por distrito sin cambiar el codigo de la nube. */ }
        requirement def RNF05_Exactitud { doc /* Errores maximos de medicion dentro de las tolerancias sanitarias. */ }
        requirement def RNF06_Proteccion { doc /* Gabinete IP65 y sondas IP67 (IEC 60529). */ }

        part def Trazabilidad {
            doc /* Que parte del sistema cumple cada requisito. */
            part sistema : Arquitectura::JASSCloroCPS;
            satisfy requirement rf01 : RF01_Adquisicion by sistema.s1;
            satisfy requirement rf02 : RF02_Procesamiento by sistema.s2;
            satisfy requirement rf03 : RF03_Dosificacion by sistema.s6;
            satisfy requirement rf04 : RF04_RespuestaLocal by sistema.s6;
            satisfy requirement rf05 : RF05_Notificacion by sistema.s3;
            satisfy requirement rf06 : RF06_Buffer by sistema.s2;
            satisfy requirement rf07 : RF07_Historico by sistema.s4;
            satisfy requirement rf08 : RF08_Visualizacion by sistema.s5;
            satisfy requirement rnf01 : RNF01_Consumo by sistema.energia;
            satisfy requirement rnf02 : RNF02_Autonomia by sistema.energia;
            satisfy requirement rnf03 : RNF03_CalidadDatos by sistema.s4;
            satisfy requirement rnf04 : RNF04_Escalabilidad by sistema.s4;
            satisfy requirement rnf05 : RNF05_Exactitud by sistema.s1;
            satisfy requirement rnf06 : RNF06_Proteccion by sistema;
        }
    }

    // =====================================================================
    // 7. VISTAS
    // =====================================================================
    package Vistas {
        // Figura 1: contexto (caja negra). Interesados: docente, ATM, JASS.
        view Vista_1_Contexto { expose Contexto::contextoJASS::*; }
        // Figura 2: Sistema de Sistemas distrital. Interesados: ATM y Centro de Salud.
        view Vista_2_SoS { expose Contexto::sosDistrital::*; }
        // Figura 3: descomposicion: el sistema y los bloques (part def) de sus subsistemas.
        view Vista_3_Descomposicion {
            expose Arquitectura::JASSCloroCPS;
            expose Subsistemas::SubsistemaEnergia;
            expose Subsistemas::S1_Adquisicion;
            expose Subsistemas::S2_Procesamiento;
            expose Subsistemas::S3_Comunicacion;
            expose Subsistemas::S4_Almacenamiento;
            expose Subsistemas::S5_Visualizacion;
            expose Subsistemas::S6_AlertasActuacion;
            expose Subsistemas::S7_AnaliticaIA;
        }
        // Figura 4: conexion entre subsistemas (caja blanca).
        view Vista_4_Interconexion { expose Arquitectura::JASSCloroCPS::*; }
    }
}
