DROP TABLE IF EXISTS orden_items CASCADE;
DROP TABLE IF EXISTS ordenes CASCADE;
DROP TABLE IF EXISTS inventario CASCADE;
DROP TABLE IF EXISTS productos CASCADE;
DROP TABLE IF EXISTS usuarios CASCADE;

-- Tabla de Usuarios
CREATE TABLE usuarios (
    id_usuario SERIAL PRIMARY KEY,
    nombre TEXT NOT NULL,
    email TEXT UNIQUE NOT NULL,
    creado_en TIMESTAMP DEFAULT now()
);

-- Tabla de Productos
CREATE TABLE productos (
    id_producto SERIAL PRIMARY KEY,
    nombre TEXT NOT NULL,
    precio NUMERIC(10,2) NOT NULL,
    activo BOOLEAN DEFAULT TRUE
);


CREATE TABLE inventario (
    id_producto INT PRIMARY KEY REFERENCES productos(id_producto) ON DELETE CASCADE,
    stock INT NOT NULL CHECK(stock >= 0)
);

-- Tabla de Órdenes
CREATE TABLE ordenes (
    id_orden SERIAL PRIMARY KEY,
    id_usuario INT REFERENCES usuarios(id_usuario) ON DELETE RESTRICT,
    fecha DATE NOT NULL,
    total NUMERIC(12,2) DEFAULT 0
);

-- Índices para optimizar búsquedas por fecha y usuario
CREATE INDEX idx_ordenes_fecha ON ordenes(fecha);
CREATE INDEX idx_ordenes_usuario ON ordenes(id_usuario);

CREATE TABLE orden_items (
    id_item SERIAL PRIMARY KEY,
    id_orden INT REFERENCES ordenes(id_orden) ON DELETE CASCADE,
    id_producto INT REFERENCES productos(id_producto),
    cantidad INT NOT NULL CHECK(cantidad > 0),
    precio_unitario NUMERIC(10,2) NOT NULL
);



-- Usuarios
INSERT INTO usuarios (nombre, email, creado_en) VALUES
('Juan Perez', 'juan.perez@email.com', '2022-01-10 10:00:00'),
('Maria Garcia', 'maria.g@email.com', '2022-05-15 11:30:00'),
('Carlos Ruiz', 'cruiz88@email.com', '2022-08-20 09:15:00'),
('Ana Lopez', 'alopez@email.com', '2022-11-05 14:45:00'),
('Luis Diaz', 'ldiaz@email.com', '2022-12-01 18:20:00');

-- Productos
INSERT INTO productos (nombre, precio, activo) VALUES
('Laptop Pro 15', 1200.00, TRUE),
('Mouse Inalámbrico', 25.00, TRUE),
('Teclado Mecánico', 80.00, TRUE),
('Monitor 24 Pulgadas', 150.00, TRUE),
('Audífonos Gamer', 60.00, TRUE);

-- Inventario
INSERT INTO inventario (id_producto, stock) VALUES
(1, 10), -- Laptop
(2, 3),  -- Mouse (Stock crítico)
(3, 15), -- Teclado
(4, 5),  -- Monitor (Stock crítico)
(5, 20); -- Audífonos

-- Órdenes (Diciembre 2022 y otras fechas)
INSERT INTO ordenes (id_usuario, fecha, total) VALUES
(1, '2022-03-15', 1225.00),
(2, '2022-12-05', 80.00),
(1, '2022-12-10', 150.00),
(4, '2022-12-20', 25.00),
(1, '2022-12-28', 60.00);

-- Items de Orden
INSERT INTO orden_items (id_orden, id_producto, cantidad, precio_unitario) VALUES
(1, 1, 1, 1200.00),
(1, 2, 1, 25.00),
(2, 3, 1, 80.00),
(3, 4, 1, 150.00),
(4, 2, 1, 25.00),
(5, 5, 1, 60.00);

--Consultas

-- A) Oferta verano: actualizar precio –20%
UPDATE productos 
SET precio = ROUND(precio * 0.80, 2)
WHERE activo = TRUE;

-- B) Stock crítico (≤ 5 unidades)
SELECT p.id_producto, p.nombre, i.stock
FROM inventario i
JOIN productos p ON i.id_producto = p.id_producto
WHERE i.stock <= 5;

-- C) Simular compra (al menos 3 productos)
-- 1) Crear la orden
INSERT INTO ordenes (id_usuario, fecha) 
VALUES (3, '2022-12-15') 
RETURNING id_orden; -- Supongamos que retorna ID 6

-- 2) Insertar ítems para la orden 6
INSERT INTO orden_items (id_orden, id_producto, cantidad, precio_unitario) VALUES 
(6, 1, 1, 1200.00),
(6, 2, 2, 25.00),
(6, 3, 1, 80.00);

-- 3) Cálculo de Totales con IVA (19%)
SELECT 
    SUM(cantidad * precio_unitario) AS subtotal,
    ROUND(SUM(cantidad * precio_unitario) * 0.19, 2) AS iva,
    ROUND(SUM(cantidad * precio_unitario) * 1.19, 2) AS total_con_iva
FROM orden_items
WHERE id_orden = 6;

-- D) Total de ventas diciembre 2022
SELECT SUM(oi.cantidad * oi.precio_unitario) AS total_neto_diciembre
FROM ordenes o
JOIN orden_items oi ON oi.id_orden = o.id_orden
WHERE o.fecha BETWEEN '2022-12-01' AND '2022-12-31';

-- E) Comportamiento del usuario con más compras (2022)
-- Definido por número de órdenes realizadas
WITH por_usuario AS (
  SELECT 
    u.nombre, 
    u.email, 
    COUNT(o.id_orden) AS total_ordenes
  FROM usuarios u
  JOIN ordenes o ON u.id_usuario = o.id_usuario
  WHERE o.fecha BETWEEN '2022-01-01' AND '2022-12-31'
  GROUP BY u.id_usuario, u.nombre, u.email
)
SELECT * FROM por_usuario
ORDER BY total_ordenes DESC
LIMIT 1;

-- Listado de productos comprados por ese usuario top 
-- En este caso, el usuario con más órdenes es Juan Perez (ID 1)
SELECT o.fecha, p.nombre AS producto, oi.cantidad
FROM ordenes o
JOIN orden_items oi ON o.id_orden = oi.id_orden
JOIN productos p ON oi.id_producto = p.id_producto
WHERE o.id_usuario = 1 AND o.fecha >= '2022-01-01';