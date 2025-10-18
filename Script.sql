-- ==================================================
-- SISTEMA DE GESTIÓN DE CEMENTERIO
-- Base de datos en PostgreSQL
-- ==================================================

CREATE TYPE TYPE_ESPACIO AS ENUM ('NICHO', 'TIERRA');
CREATE TYPE TYPE_ESTADO AS ENUM ('ACTIVO', 'EXHUMADO', 'TRASLADADO_CEMENTERIO', 'TRASLADADO_PANTEON');


CREATE TABLE CEM_LOCACION (
    LOC_ID SERIAL PRIMARY KEY,
    LOC_AREA VARCHAR(100) NOT NULL,
    LOC_DESCRIPCION TEXT,
    LOC_CREACION TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    LOC_UPDATE TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE CEM_PANTEONES (
    PAN_ID SERIAL PRIMARY KEY,
    PAN_NO_PANTEON VARCHAR(20) UNIQUE NOT NULL,
    PAN_LOCACION_ID INTEGER REFERENCES CEM_LOCACION(LOC_ID),
    PAN_CAPACIDAD_MAXIMA INTEGER DEFAULT 6,
    PAN_DESCRIPCION TEXT,
    PAN_CREACION TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    PAN_UPDATE TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE CEM_ESPACIOS (
    ESP_ID SERIAL PRIMARY KEY,
    ESP_ESPACIO TYPE_ESPACIO NOT NULL,
    ESP_PANTEON INTEGER REFERENCES CEM_PANTEONES(PAN_ID),
    ESP_LOCACION INTEGER REFERENCES CEM_LOCACION(LOC_ID) NOT NULL,
    ESP_NO_ESPACIO VARCHAR(20) NOT NULL, 
    ESP_OCUPADO BOOLEAN DEFAULT FALSE,
    ESP_VALOR_TOTAL DECIMAL(10,2) NOT NULL DEFAULT 0,
    ESP_TOTAL_PAGADO DECIMAL(10,2) NOT NULL DEFAULT 0,
    ESP_RESTANTE_PAGO DECIMAL(10,2) GENERATED ALWAYS AS (ESP_VALOR_TOTAL - ESP_TOTAL_PAGADO) STORED,
    ESP_CUOTAS INTEGER DEFAULT 1,
    ESP_CUOTAS_RESTANTES INTEGER DEFAULT 1,
    ESP_CREACION TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    ESP_UPDATE TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT UNI_NUMERO_ESPACIOS UNIQUE (ESP_NO_ESPACIO, ESP_LOCACION),
    CONSTRAINT CHE_PANTEON_NICHOS CHECK (
        (ESP_ESPACIO = 'NICHO' AND ESP_PANTEON IS NOT NULL) OR 
        (ESP_ESPACIO = 'TIERRA' AND ESP_PANTEON IS NULL)
    ),
    CONSTRAINT CHE_POSITIVOS CHECK (ESP_VALOR_TOTAL >= 0 AND ESP_TOTAL_PAGADO >= 0),
    CONSTRAINT CHE_CUOTAS    CHECK (ESP_CUOTAS > 0 AND ESP_CUOTAS_RESTANTES >= 0)
);

CREATE TABLE CEM_ENCARGADO (
    ENC_ID SERIAL PRIMARY KEY,
    ENC_PRIMER_NOMBRE    VARCHAR(20) NOT NULL,
    ENC_SEGUNDO_NOMBRE   VARCHAR(20),
    ENC_PRIMER_APELLIDO  VARCHAR(15) NOT NULL,
    ENC_SEGUNDO_APELLIDO VARCHAR(15),
    ENC_TELEFONO_UNO     INTEGER,
    ENC_TELEFONO_DOS     INTEGER,
    ENC_DPI              INTEGER UNIQUE,
    ENC_DIRECCION        TEXT,
    ENC_PANTEONES        INTEGER REFERENCES CEM_PANTEONES(PAN_ID),
    ENC_CREACION TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    ENC_UPDATE TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE CEM_DIFUNTOS (
    DIF_ID SERIAL PRIMARY KEY,
    DIF_PRIMER_NOMBRE    VARCHAR(20) NOT NULL,
    DIF_SEGUNDO_NOMBRE   VARCHAR(20),
    DIF_PRIMER_APELLIDO  VARCHAR(15) NOT NULL,
    DIF_SEGUNDO_APELLIDO VARCHAR(15),
    DIF_DPI              INTEGER UNIQUE,
    DIF_ESPACIOS INTEGER REFERENCES CEM_ESPACIOS(ESP_ID),
    DIF_FECHA_DEFUNCION DATE,
    DIF_FECHA_ENTIERRO  DATE,
    DIF_CREACION TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    DIF_UPDATE TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE CEM_ESTADOS (
    EST_ID SERIAL PRIMARY KEY,
    EST_TIPO TYPE_ESTADO NOT NULL UNIQUE, 
    EST_DESCRIPCION VARCHAR(100) NOT NULL, 
    EST_CREACION TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

INSERT INTO CEM_ESTADOS (EST_TIPO, EST_DESCRIPCION) VALUES 
('ACTIVO', 'Difunto en estado activo'),
('EXHUMADO', 'Difunto exhumado del espacio'),
('TRASLADADO_CEMENTERIO', 'Trasladado a otro cementerio'),
('TRASLADADO_PANTEON', 'Trasladado a otro panteón');


CREATE TABLE CEM_MOVIMIENTOS (
    MOV_ID SERIAL PRIMARY KEY,
    MOV_FECHA DATE NOT NULL DEFAULT CURRENT_DATE,
    MOV_ESTADOS INTEGER REFERENCES CEM_ESTADOS(EST_ID) NOT NULL,
    MOV_DIFUNTOS INTEGER REFERENCES CEM_DIFUNTOS(DIF_ID) NOT NULL,
    MOV_OBSERVACIONES TEXT,
    MOV_CREACION TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

CREATE TABLE CEM_TRANSACCIONES (
    TRA_ID SERIAL PRIMARY KEY,
    TRA_FECHA_PAGO DATE NOT NULL DEFAULT CURRENT_DATE,
    TRA_ABONO DECIMAL(10,2) NOT NULL,
    TRA_DOCUMENTO VARCHAR(20),
    TRA_ESPACIOS INTEGER REFERENCES CEM_ESPACIOS(ESP_ID) NOT NULL,
    TRA_OBSERVACIONES TEXT,
    TRA_CREACION TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    CONSTRAINT CHE_ABONO_POS CHECK (TRA_ABONO > 0)
);

CREATE INDEX IDX_ESPACIOS_TIPO ON CEM_ESPACIOS(ESP_ESPACIO);
CREATE INDEX IDX_ESPACIOS_OCUPADO ON CEM_ESPACIOS(ESP_OCUPADO);
CREATE INDEX IDX_ESPACIOS_LOCACION ON CEM_ESPACIOS(ESP_LOCACION);
CREATE INDEX IDX_DIFUNTOS_ESPACIO ON CEM_DIFUNTOS(DIF_ESPACIOS);
CREATE INDEX IDX_TRANSACCIONES_ESPACIO ON CEM_TRANSACCIONES(TRA_ESPACIOS);
CREATE INDEX IDX_TRANSACCIONES_FECHA ON CEM_TRANSACCIONES(TRA_FECHA_PAGO);
CREATE INDEX IDX_MOVIMIENTOS_DIFUNTO ON CEM_MOVIMIENTOS(MOV_DIFUNTOS);
CREATE INDEX IDX_PANTEONES_CODIGO ON CEM_PANTEONES(PAN_NO_PANTEON);
CREATE INDEX IDX_ESPACIOS_PANTEON_NUMERO ON CEM_ESPACIOS(ESP_PANTEON, ESP_NO_ESPACIO);

CREATE OR REPLACE FUNCTION fn_actualizar_timestamp()
RETURNS TRIGGER 
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_TABLE_NAME = 'cem_locacion' THEN
        NEW.loc_update = NOW();
    ELSIF TG_TABLE_NAME = 'cem_panteones' THEN
        NEW.pan_update = NOW();
    ELSIF TG_TABLE_NAME = 'cem_espacios' THEN
        NEW.esp_update = NOW();
    ELSIF TG_TABLE_NAME = 'cem_encargado' THEN
        NEW.enc_update = NOW();
    ELSIF TG_TABLE_NAME = 'cem_difuntos' THEN
        NEW.dif_update = NOW();
    END IF;
    
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION fn_actualizar_pagos()
RETURNS TRIGGER 
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE cem_espacios 
    SET 
        esp_total_pagado = esp_total_pagado + NEW.tra_abono,
        esp_cuotas_restantes = GREATEST(esp_cuotas_restantes - 1, 0)
    WHERE esp_id = NEW.tra_espacios;
    
    UPDATE cem_espacios 
    SET esp_ocupado = TRUE
    WHERE esp_id = NEW.tra_espacios 
    AND esp_total_pagado >= esp_valor_total;
    
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION fn_crear_movimiento_inicial()
RETURNS TRIGGER 
LANGUAGE plpgsql
AS $$
DECLARE
    estado_activo_id INTEGER;
BEGIN
    SELECT est_id INTO estado_activo_id 
    FROM cem_estados 
    WHERE est_tipo = 'ACTIVO';
    
    INSERT INTO cem_movimientos (mov_difuntos, mov_estados, mov_observaciones)
    VALUES (NEW.dif_id, estado_activo_id, 'Registro inicial del difunto');
    
    RETURN NEW;
END;
$$;

CREATE OR REPLACE FUNCTION fn_validar_capacidad_panteon()
RETURNS TRIGGER 
LANGUAGE plpgsql
AS $$
DECLARE
    capacidad_maxima INTEGER;
    numero_nicho INTEGER;
BEGIN
    SELECT pan_capacidad_maxima INTO capacidad_maxima
    FROM cem_panteones
    WHERE pan_id = NEW.esp_panteon;
    
    BEGIN
        numero_nicho := CAST(NEW.esp_no_espacio AS INTEGER);
    EXCEPTION
        WHEN OTHERS THEN
            RETURN NEW;
    END;
    
    IF numero_nicho > capacidad_maxima THEN
        RAISE EXCEPTION 'El nicho % excede la capacidad máxima del panteón (%)', 
                        numero_nicho, capacidad_maxima;
    END IF;
    
    RETURN NEW;
END;
$$;


CREATE TRIGGER trg_update_locacion 
    BEFORE UPDATE ON cem_locacion 
    FOR EACH ROW 
    EXECUTE FUNCTION fn_actualizar_timestamp();

CREATE TRIGGER trg_update_panteones 
    BEFORE UPDATE ON cem_panteones 
    FOR EACH ROW 
    EXECUTE FUNCTION fn_actualizar_timestamp();

CREATE TRIGGER trg_update_espacios 
    BEFORE UPDATE ON cem_espacios 
    FOR EACH ROW 
    EXECUTE FUNCTION fn_actualizar_timestamp();

CREATE TRIGGER trg_update_encargado 
    BEFORE UPDATE ON cem_encargado 
    FOR EACH ROW 
    EXECUTE FUNCTION fn_actualizar_timestamp();

CREATE TRIGGER trg_update_difuntos 
    BEFORE UPDATE ON cem_difuntos 
    FOR EACH ROW 
    EXECUTE FUNCTION fn_actualizar_timestamp();

CREATE TRIGGER trg_actualizar_pagos
    AFTER INSERT ON cem_transacciones
    FOR EACH ROW
    EXECUTE FUNCTION fn_actualizar_pagos();

CREATE TRIGGER trg_movimiento_inicial
    AFTER INSERT ON cem_difuntos
    FOR EACH ROW
    EXECUTE FUNCTION fn_crear_movimiento_inicial();

CREATE TRIGGER trg_validar_capacidad
    BEFORE INSERT OR UPDATE ON cem_espacios
    FOR EACH ROW
    WHEN (NEW.esp_panteon IS NOT NULL AND NEW.esp_espacio = 'NICHO')
    EXECUTE FUNCTION fn_validar_capacidad_panteon();


CREATE VIEW VW_ESPACIOS_DISPONIBLES AS
SELECT 
    e.*,
    l.LOC_AREA,
    l.LOC_DESCRIPCION as area_descripcion,
    p.PAN_NO_PANTEON
FROM CEM_ESPACIOS e
JOIN CEM_LOCACION l ON e.ESP_LOCACION = l.LOC_ID
LEFT JOIN CEM_PANTEONES p ON e.ESP_PANTEON = p.PAN_ID
WHERE e.ESP_OCUPADO = FALSE;

CREATE VIEW VW_RESUMEN_PAGOS AS
SELECT 
    e.ESP_ID,
    e.ESP_NO_ESPACIO,
    e.ESP_ESPACIO,
    e.ESP_VALOR_TOTAL,
    e.ESP_TOTAL_PAGADO,
    e.ESP_RESTANTE_PAGO,
    e.ESP_CUOTAS,
    e.ESP_CUOTAS_RESTANTES,
    CASE 
        WHEN e.ESP_TOTAL_PAGADO >= e.ESP_VALOR_TOTAL THEN 'PAGADO'
        WHEN e.ESP_TOTAL_PAGADO > 0 THEN 'PARCIAL'
        ELSE 'PENDIENTE'
    END as estado_pago
FROM CEM_ESPACIOS e;

CREATE VIEW VW_DIFUNTOS_COMPLETO AS
SELECT 
    d.dif_id,
    d.dif_primer_nombre,
    d.dif_segundo_nombre,
    d.dif_primer_apellido,
    d.dif_segundo_apellido,
    d.dif_dpi,
    d.dif_fecha_defuncion,
    d.dif_fecha_entierro,
    d.dif_creacion,
    d.dif_update,
    e.esp_id,
    e.esp_no_espacio as numero_nicho,
    e.esp_espacio as tipo_espacio,
    e.esp_ocupado,
    p.pan_id,
    p.pan_no_panteon as codigo_panteon,
    p.pan_descripcion as nombre_panteon,
    p.pan_capacidad_maxima,
    l.loc_id,
    l.loc_area,
    l.loc_descripcion as area_descripcion,
    est.est_descripcion as estado_actual,
    mov.mov_fecha as fecha_ultimo_movimiento
FROM cem_difuntos d
LEFT JOIN cem_espacios e ON d.dif_espacios = e.esp_id
LEFT JOIN cem_panteones p ON e.esp_panteon = p.pan_id
LEFT JOIN cem_locacion l ON e.esp_locacion = l.loc_id
LEFT JOIN LATERAL (
    SELECT DISTINCT ON (m.mov_difuntos) 
        m.mov_difuntos, 
        est.est_descripcion,
        m.mov_fecha
    FROM cem_movimientos m
    JOIN cem_estados est ON m.mov_estados = est.est_id
    WHERE m.mov_difuntos = d.dif_id
    ORDER BY m.mov_difuntos, m.mov_fecha DESC, m.mov_id DESC
) est ON true
LEFT JOIN LATERAL (
    SELECT mov_fecha
    FROM cem_movimientos
    WHERE mov_difuntos = d.dif_id
    ORDER BY mov_fecha DESC
    LIMIT 1
) mov ON true;

CREATE VIEW VW_ESPACIOS_COMPLETO AS
SELECT 
    e.esp_id,
    e.esp_espacio,
    e.esp_no_espacio as numero_espacio,
    e.esp_ocupado,
    e.esp_valor_total,
    e.esp_total_pagado,
    e.esp_restante_pago,
    e.esp_cuotas,
    e.esp_cuotas_restantes,
    p.pan_id,
    p.pan_no_panteon as codigo_panteon,
    p.pan_descripcion as nombre_panteon,
    p.pan_capacidad_maxima,
    l.loc_id,
    l.loc_area,
    l.loc_descripcion as area_descripcion,
    d.dif_id,
    d.dif_primer_nombre,
    d.dif_segundo_nombre,
    d.dif_primer_apellido,
    d.dif_segundo_apellido,
    d.dif_dpi
FROM cem_espacios e
LEFT JOIN cem_panteones p ON e.esp_panteon = p.pan_id
JOIN cem_locacion l ON e.esp_locacion = l.loc_id
LEFT JOIN cem_difuntos d ON e.esp_id = d.dif_espacios;

CREATE VIEW VW_PANTEONES_OCUPACION AS
SELECT 
    p.pan_id,
    p.pan_no_panteon as codigo_panteon,
    p.pan_descripcion as nombre_panteon,
    p.pan_capacidad_maxima,
    l.loc_area,
    l.loc_descripcion as area_descripcion,
    COUNT(e.esp_id) as total_nichos_creados,
    COUNT(CASE WHEN e.esp_ocupado = true THEN 1 END) as nichos_ocupados,
    COUNT(CASE WHEN e.esp_ocupado = false THEN 1 END) as nichos_disponibles,
    p.pan_capacidad_maxima - COUNT(CASE WHEN e.esp_ocupado = true THEN 1 END) as nichos_sin_crear,
    ROUND(
        (COUNT(CASE WHEN e.esp_ocupado = true THEN 1 END)::numeric / 
        NULLIF(p.pan_capacidad_maxima, 0)) * 100, 
        2
    ) as porcentaje_ocupacion
FROM cem_panteones p
JOIN cem_locacion l ON p.pan_locacion_id = l.loc_id
LEFT JOIN cem_espacios e ON p.pan_id = e.esp_panteon AND e.esp_espacio = 'NICHO'
GROUP BY p.pan_id, p.pan_no_panteon, p.pan_descripcion, 
         p.pan_capacidad_maxima, l.loc_area, l.loc_descripcion;

CREATE VIEW VW_DEUDORES AS
SELECT 
    e.esp_id,
    e.esp_no_espacio,
    p.pan_no_panteon as codigo_panteon,
    p.pan_descripcion as nombre_panteon,
    l.loc_area,
    e.esp_valor_total,
    e.esp_total_pagado,
    e.esp_restante_pago,
    e.esp_cuotas,
    e.esp_cuotas_restantes,
    d.dif_id,
    CONCAT(d.dif_primer_nombre, ' ', 
           COALESCE(d.dif_segundo_nombre || ' ', ''), 
           d.dif_primer_apellido, ' ', 
           COALESCE(d.dif_segundo_apellido, '')) as nombre_completo_difunto,
    enc.enc_id,
    CONCAT(enc.enc_primer_nombre, ' ', 
           COALESCE(enc.enc_segundo_nombre || ' ', ''), 
           enc.enc_primer_apellido, ' ', 
           COALESCE(enc.enc_segundo_apellido, '')) as nombre_completo_encargado,
    enc.enc_telefono_uno,
    enc.enc_telefono_dos
FROM cem_espacios e
JOIN cem_panteones p ON e.esp_panteon = p.pan_id
JOIN cem_locacion l ON e.esp_locacion = l.loc_id
LEFT JOIN cem_difuntos d ON e.esp_id = d.dif_espacios
LEFT JOIN cem_encargado enc ON p.pan_id = enc.enc_panteones
WHERE e.esp_restante_pago > 0
ORDER BY e.esp_restante_pago DESC;


COMMENT ON TABLE cem_panteones IS 'Estructuras físicas de panteones en el cementerio';
COMMENT ON COLUMN cem_panteones.pan_no_panteon IS 'Código único del panteón (ej: A-001)';
COMMENT ON COLUMN cem_panteones.pan_descripcion IS 'Nombre o descripción del panteón (ej: Familia López)';
COMMENT ON TABLE cem_espacios IS 'Espacios de entierro (nichos o tierra)';
COMMENT ON COLUMN cem_espacios.esp_no_espacio IS 'Número del nicho (1-7) o identificador del espacio';
COMMENT ON COLUMN cem_espacios.esp_ocupado IS 'Indica si el espacio está ocupado por un difunto';
COMMENT ON TABLE cem_difuntos IS 'Registro de difuntos en el cementerio';
COMMENT ON COLUMN cem_difuntos.dif_espacios IS 'Referencia al espacio donde está el difunto';

