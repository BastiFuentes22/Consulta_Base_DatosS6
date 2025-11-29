/* 
  Trabajo Sumativo Semana 6
  Alumno: Bastian Fuentes
  Asignatura: Consulta de Bases de Datos
*/

-----------------------------
-- CASO 1: Reportería de Asesorías
-----------------------------

SELECT
    p.id_profesional                                              AS ID_PROFESIONAL,
    -- nombre completo (función de caracteres || para concatenar)
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre            AS NOMBRE_COMPLETO,
    
    -- totales por sector, redondeados a entero
    ROUND(SUM(t.num_banca), 0)                                    AS NUM_ASESORIAS_BANCA,
    ROUND(SUM(t.total_banca), 0)                                  AS TOTAL_HONORARIOS_BANCA,
    ROUND(SUM(t.num_retail), 0)                                   AS NUM_ASESORIAS_RETAIL,
    ROUND(SUM(t.total_retail), 0)                                 AS TOTAL_HONORARIOS_RETAIL,
    
    -- totales generales
    ROUND(SUM(t.num_banca + t.num_retail), 0)                     AS TOTAL_ASESORIAS,
    ROUND(SUM(t.total_banca + t.total_retail), 0)                 AS TOTAL_HONORARIOS
FROM
    profesional p
    JOIN (
    
        -- Parte 1: asesorías de BANCA (COD_SECTOR = 3)
    
        SELECT
            a.id_profesional                       AS id_profesional,
            COUNT(*)                               AS num_banca,
            SUM(a.honorario)                       AS total_banca,
            0                                      AS num_retail,
            0                                      AS total_retail
        FROM
            asesoria a
            JOIN empresa e ON a.cod_empresa = e.cod_empresa
            JOIN sector  s ON e.cod_sector = s.cod_sector
        WHERE
            s.cod_sector = 3                       -- Banca
        GROUP BY
            a.id_profesional

        UNION ALL

        -- Parte 2: asesorías de RETAIL (COD_SECTOR = 4)
        
        SELECT
            a.id_profesional                       AS id_profesional,
            0                                      AS num_banca,
            0                                      AS total_banca,
            COUNT(*)                               AS num_retail,
            SUM(a.honorario)                       AS total_retail
        FROM
            asesoria a
            JOIN empresa e ON a.cod_empresa = e.cod_empresa
            JOIN sector  s ON e.cod_sector = s.cod_sector
        WHERE
            s.cod_sector = 4                       -- Retail
        GROUP BY
            a.id_profesional
    ) t
        ON p.id_profesional = t.id_profesional
GROUP BY
    p.id_profesional,
    p.appaterno,
    p.apmaterno,
    p.nombre
HAVING
    -- solo los que tienen al menos una asesoría en Banca y una en Retail
    SUM(t.num_banca)  > 0
    AND SUM(t.num_retail) > 0
ORDER BY
    ID_PROFESIONAL ASC;


-----------------------------
-- CASO 2: Resumen de Honorarios
-----------------------------

-- 1) Creación de la tabla REPORTE_MES

-- DROP TABLE REPORTE_MES

CREATE TABLE REPORTE_MES (
    ID_PROFESIONAL          NUMBER(10),
    NOMBRE_COMPLETO         VARCHAR2(60),
    NOMBRE_PROFESION        VARCHAR2(40),
    COMUNA_RESIDENCIA       VARCHAR2(40),
    NUM_ASESORIAS           NUMBER(5),
    TOTAL_HONORARIOS        NUMBER(15),
    PROMEDIO_HONORARIOS     NUMBER(15),
    MIN_HONORARIO           NUMBER(15),
    MAX_HONORARIO           NUMBER(15)
);

-- 2) Carga de datos en REPORTE_MES

INSERT INTO REPORTE_MES (
    ID_PROFESIONAL,
    NOMBRE_COMPLETO,
    NOMBRE_PROFESION,
    COMUNA_RESIDENCIA,
    NUM_ASESORIAS,
    TOTAL_HONORARIOS,
    PROMEDIO_HONORARIOS,
    MIN_HONORARIO,
    MAX_HONORARIO
)
SELECT
    p.id_profesional                                                     AS ID_PROFESIONAL,
    
    -- nombre completo del profesional
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre                 AS NOMBRE_COMPLETO,
    
    -- nombre de la profesión
    pr.nombre_profesion                                                  AS NOMBRE_PROFESION,

    -- comuna de residencia
    c.nom_comuna                                                         AS COMUNA_RESIDENCIA,
    
    -- número de asesorías terminadas en abril del año pasado
    COUNT(*)                                                             AS NUM_ASESORIAS,
    
    -- montos de honorarios (redondeados a entero)
    ROUND(SUM(a.honorario), 0)                                           AS TOTAL_HONORARIOS,
    ROUND(AVG(a.honorario), 0)                                           AS PROMEDIO_HONORARIOS,
    ROUND(MIN(a.honorario), 0)                                           AS MIN_HONORARIO,
    ROUND(MAX(a.honorario), 0)                                           AS MAX_HONORARIO
FROM
    profesional p
    JOIN asesoria a   ON p.id_profesional = a.id_profesional
    JOIN profesion pr ON p.cod_profesion  = pr.cod_profesion
    JOIN comuna c     ON p.cod_comuna     = c.cod_comuna
WHERE
    -- asesorías finalizadas en ABRIL del año pasado
    a.fin_asesoria >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -9)
    AND a.fin_asesoria <  ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -8)
GROUP BY
    p.id_profesional,
    p.appaterno,
    p.apmaterno,
    p.nombre,
    pr.nombre_profesion,
    c.nom_comuna
ORDER BY
    p.id_profesional;


-- 3) Consulta de verificación de REPORTE_MES

SELECT *
FROM REPORTE_MES
ORDER BY ID_PROFESIONAL;


-----------------------------
-- CASO 3: Modificación de Honorarios
-----------------------------

-- 1) REPORTE ANTES DE LA MODIFICACIÓN DE SUELDO

SELECT
    p.id_profesional                                             AS ID_PROFESIONAL,
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre         AS NOMBRE_COMPLETO,
    
    -- total de honorarios en MARZO del año pasado
    ROUND(SUM(a.honorario), 0)                                   AS TOTAL_HONORARIOS_MARZO,
    
    -- sueldo actual
    p.sueldo                                                     AS SUELDO_ACTUAL
FROM
    profesional p
    JOIN asesoria a ON p.id_profesional = a.id_profesional
WHERE
    -- asesorías finalizadas en MARZO del año pasado
    a.fin_asesoria >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -10)
    AND a.fin_asesoria <  ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -9)
GROUP BY
    p.id_profesional,
    p.appaterno,
    p.apmaterno,
    p.nombre,
    p.sueldo
ORDER BY
    p.id_profesional;

-- 2) ACTUALIZACIÓN DE SUELDOS SEGÚN TOTAL HONORARIOS

UPDATE profesional p
SET sueldo =
    p.sueldo *
    CASE
        WHEN (
            -- total honorarios de marzo del año pasado
            SELECT SUM(a.honorario)
            FROM asesoria a
            WHERE a.id_profesional = p.id_profesional
              AND a.fin_asesoria >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -10)
              AND a.fin_asesoria <  ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -9)
        ) < 1000000
        THEN 1.10   -- aumento 10%
        
        WHEN (
            SELECT SUM(a.honorario)
            FROM asesoria a
            WHERE a.id_profesional = p.id_profesional
              AND a.fin_asesoria >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -10)
              AND a.fin_asesoria <  ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -9)
        ) >= 1000000
        THEN 1.15   -- aumento 15%
        
        ELSE 1       -- si no tuvo asesorías en marzo, no se modifica el sueldo
    END
WHERE
    -- solo profesionales que tengan al menos una asesoría finalizada
    -- en MARZO del año pasado
    EXISTS (
        SELECT 1
        FROM asesoria a
        WHERE a.id_profesional = p.id_profesional
          AND a.fin_asesoria >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -10)
          AND a.fin_asesoria <  ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -9)
    );

-- 3) REPORTE DESPUÉS DE LA MODIFICACIÓN DE SUELDO

SELECT
    p.id_profesional                                             AS ID_PROFESIONAL,
    p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre         AS NOMBRE_COMPLETO,
    
    -- total de honorarios en MARZO del año pasado
    ROUND(SUM(a.honorario), 0)                                   AS TOTAL_HONORARIOS_MARZO,
    
    -- sueldo actualizado
    p.sueldo                                                     AS SUELDO_ACTUALIZADO
FROM
    profesional p
    JOIN asesoria a ON p.id_profesional = a.id_profesional
WHERE
    a.fin_asesoria >= ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -10)
    AND a.fin_asesoria <  ADD_MONTHS(TRUNC(SYSDATE, 'YYYY'), -9)
GROUP BY
    p.id_profesional,
    p.appaterno,
    p.apmaterno,
    p.nombre,
    p.sueldo
ORDER BY
    p.id_profesional;
