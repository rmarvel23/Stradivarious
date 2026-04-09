# 1. Número de compras realizadas por clientes ordenado por el número de compras
USE prueba;

SELECT customer_id, COUNT(DISTINCT order_id) AS num_compras #cuento los id de pedidos distintos y le doy un alias
FROM orderlines
GROUP BY customer_id #agrupor por el id de cliente
ORDER BY num_compras DESC; #ordeno de manera descendiente

# 2. Cantidad de productos por pedido

SELECT *
FROM orderlines;

SELECT order_id, SUM(product_qty) AS total_productos #sumo los productos y les doy un alias
FROM orderlines
GROUP BY order_id #agrupo por id de pedido y así veo los productos totales por pedido
ORDER BY total_productos DESC; #ordeno

#3. Ingreso (€) por cliente ordenado por cliente que más ingreso ha generado

SELECT customer_id, SUM(product_qty * product_price) AS ingreso_total #para calcular el ingreos generado, sumo el resultado entre cantidad de productos y precio
FROM orderlines
GROUP BY customer_id #agrupo por id de cliente
ORDER BY ingreso_total DESC; # ordeno

# 4. ¿Todos los usuarios han hecho pedidos?

SELECT 
	CASE WHEN COUNT(*) = 0 THEN 'TRUE' ELSE 'FALSE' END AS todos_compraron # aquí establecemos una expresión booleana que dará TRUE si no hay clientes sin pedidos
FROM customers c
WHERE NOT EXISTS ( #se buscan los clientes que no tiene ningún pedido
  SELECT 1 FROM orderlines o WHERE o.customer_id = c.customer_id # esta subconsulta busca si existen pedidos en orderlines para el cliente actual (c.customer_id)
); #si no existe, la condición not exists será verdadera

#Quiero comprobar qué cliente no compró 

SELECT customer_id, email
FROM customers c
WHERE NOT EXISTS (
  SELECT 1 FROM orderlines o WHERE o.customer_id = c.customer_id
);

#5. Top 10 productos con menos unidades vendidas (incluyendo productos sin ventas)

SELECT p.product_id, COALESCE(SUM(o.product_qty), 0) AS unidades_vendidas #sumamos los productos vendidos y con coalesce sustituimos NULL por 0
FROM products p
LEFT JOIN orderlines o ON p.product_id = o.product_id
GROUP BY p.product_id #agrupamos por id de producto
ORDER BY unidades_vendidas ASC #ordenamos de menos a más
LIMIT 10; #nos quedamos con los diez con menos unidades vendidas

# 6. Clientes con cesta media inferior a la de su género

-- Paso 1: calcular cesta media por cliente
WITH cesta_cliente AS ( #creamos una tabla con cliente, genero, su total de pedidos, total gastado y su media
    SELECT
        c.customer_id,
        c.gender,
        COUNT(DISTINCT o.order_id) AS num_pedidos,
        SUM(o.product_qty * o.product_price) AS facturacion,
        SUM(o.product_qty * o.product_price) / COUNT(DISTINCT o.order_id) AS cesta_media
    FROM
        customers c
    JOIN
        orderlines o ON c.customer_id = o.customer_id
    GROUP BY
        c.customer_id, c.gender
),
-- Paso 2: calcular cesta media por género
cesta_genero AS ( #creamos con un CTE otra tabla con el género y la media por género
    SELECT
        gender,
        AVG(cesta_media) AS media_genero
    FROM
        cesta_cliente
    GROUP BY
        gender
)
-- Paso 3: comparar cada cliente con la media de su género
SELECT
    cc.*, cg.media_genero #unimos las tablas y seleccionamos los datos de los que están por debajo de la media
FROM
    cesta_cliente cc
JOIN
    cesta_genero cg ON cc.gender = cg.gender
WHERE
    cc.cesta_media < cg.media_genero;

# 7.  Calcula la recency de compra (días desde la última compra) para todos los clientes con compra

SELECT customer_id,
       CURRENT_DATE - DATE(MAX(order_ts)) AS dias_desde_ultima_compra #restamos a la fecha actual el último día de compra de cada cliente 
FROM orderlines
GROUP BY customer_id #agrupamos por cliente
ORDER BY dias_desde_ultima_compra ASC;


# 8. Ranking de pedidos por cliente y quedarse con el primer pedido

WITH ranked_orders AS ( #creamos una CTE
  SELECT customer_id, order_id, #agrupamos por cliente con partition by y dentro de cada cliente ordenamos por fecha
         RANK() OVER (PARTITION BY customer_id ORDER BY order_ts) AS orden
  FROM orderlines
)
SELECT customer_id, order_id #sleeccionamos el id del cliente y del pedido del cte
FROM ranked_orders
WHERE orden = 1; #le pedimos que orden sea 1, es decir, el primero de cada cliente

# 9. Qué categoría de producto tiene el precio medio más alto?

SELECT category, AVG(product_price) as avg_price
FROM orderlines o
JOIN products p ON o.product_id = p.product_id
GROUP BY category
ORDER BY avg_price DESC
LIMIT 1;

# 10. ¿Cuál es el producto más vendido en unidades?

SELECT product_id, SUM(product_qty) as total_units
FROM orderlines
GROUP BY product_id
ORDER BY total_units DESC
LIMIT 1;

# 11. ¿Qué día se registraron más clientes?

SELECT DATE(register_ts) as date, COUNT(*) as registrations
FROM customers
GROUP BY DATE(register_ts)
ORDER BY registrations DESC
LIMIT 1;

#12. Clientes que han comprado en más de una categoría diferente

SELECT 
  o.customer_id,
  COUNT(DISTINCT p.category) AS categorias_diferentes
FROM orderlines o
JOIN products p ON o.product_id = p.product_id
GROUP BY o.customer_id
HAVING COUNT(DISTINCT p.category) > 1;

#13.Clientes con su compra más cara
WITH gasto_cliente AS (
  SELECT 
    customer_id,
    order_id,
    SUM(product_qty * product_price) AS total_pedido
  FROM orderlines
  GROUP BY customer_id, order_id
),
max_compra AS (
  SELECT 
    customer_id,
    MAX(total_pedido) AS max_compra
  FROM gasto_cliente
  GROUP BY customer_id
)
SELECT 
  c.customer_id,
  MAX(g.total_pedido) AS pedido_mas_caro
FROM gasto_cliente g
JOIN customers c ON c.customer_id = g.customer_id
GROUP BY c.customer_id;