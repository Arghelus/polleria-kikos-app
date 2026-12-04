CREATE TABLE IF NOT EXISTS rol (
    id_rol INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(30) NOT NULL UNIQUE
);

CREATE TABLE IF NOT EXISTS sede (
    id_sede INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    direccion VARCHAR(255) NOT NULL,
    latitud DECIMAL(10,7) NOT NULL,
    longitud DECIMAL(10,7) NOT NULL,
    telefono VARCHAR(15),
    hora_apertura TIME NOT NULL,
    hora_cierre TIME NOT NULL,
    radio_cobertura_km DECIMAL(5,2),
    limite_reservas_por_turno INT NOT NULL DEFAULT 5,
    estado ENUM('ACTIVA', 'INACTIVA') NOT NULL DEFAULT 'ACTIVA'
);

CREATE TABLE IF NOT EXISTS usuario (
    id_usuario BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_rol INT NOT NULL,
    telefono VARCHAR(15),
    nombres VARCHAR(100) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    fecha_creacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estado ENUM('ACTIVO', 'INACTIVO', 'BLOQUEADO') NOT NULL DEFAULT 'ACTIVO',
    CONSTRAINT fk_usuario_rol FOREIGN KEY (id_rol) REFERENCES rol(id_rol),
    CONSTRAINT uq_usuario_telefono UNIQUE (telefono)
);

CREATE TABLE IF NOT EXISTS empleado (
    id_empleado BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_usuario BIGINT NOT NULL UNIQUE,
    id_sede INT NULL,
    dni CHAR(8) NOT NULL UNIQUE,
    estado_laboral ENUM('ACTIVO', 'INACTIVO') NOT NULL DEFAULT 'ACTIVO',
    CONSTRAINT fk_empleado_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario),
    CONSTRAINT fk_empleado_sede FOREIGN KEY (id_sede) REFERENCES sede(id_sede)
);

CREATE TABLE IF NOT EXISTS direccion_cliente (
    id_direccion BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_usuario BIGINT NOT NULL,
    alias VARCHAR(50),
    direccion VARCHAR(255) NOT NULL,
    referencia VARCHAR(255),
    latitud DECIMAL(10,7) NOT NULL,
    longitud DECIMAL(10,7) NOT NULL,
    es_predeterminada BOOLEAN NOT NULL DEFAULT FALSE,
    estado ENUM('ACTIVA', 'INACTIVA') NOT NULL DEFAULT 'ACTIVA',
    CONSTRAINT fk_direccion_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario)
);

CREATE TABLE IF NOT EXISTS codigo_verificacion (
    id_codigo BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_usuario BIGINT NULL,
    telefono VARCHAR(15) NOT NULL,
    codigo_hash VARCHAR(255) NOT NULL,
    tipo ENUM('REGISTRO', 'RECUPERACION_PASSWORD') NOT NULL,
    canal ENUM('SMS', 'WHATSAPP') NOT NULL,
    fecha_generacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_expiracion DATETIME NOT NULL,
    usado BOOLEAN NOT NULL DEFAULT FALSE,
    intentos INT NOT NULL DEFAULT 0,
    CONSTRAINT fk_codigo_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario)
);

CREATE TABLE IF NOT EXISTS categoria (
    id_categoria INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(80) NOT NULL UNIQUE,
    estado ENUM('ACTIVA', 'INACTIVA') NOT NULL DEFAULT 'ACTIVA'
);

CREATE TABLE IF NOT EXISTS producto (
    id_producto BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_categoria INT NOT NULL,
    nombre VARCHAR(120) NOT NULL,
    descripcion VARCHAR(255),
    precio DECIMAL(10,2) NOT NULL,
    imagen_url VARCHAR(500),
    imagen_data MEDIUMBLOB NULL,
    imagen_mime VARCHAR(100) NULL,
    estado ENUM('ACTIVO', 'INACTIVO') NOT NULL DEFAULT 'ACTIVO',
    CONSTRAINT fk_producto_categoria FOREIGN KEY (id_categoria) REFERENCES categoria(id_categoria),
    CONSTRAINT chk_producto_precio CHECK (precio >= 0)
);

CREATE TABLE IF NOT EXISTS pedido (
    id_pedido BIGINT AUTO_INCREMENT PRIMARY KEY,
    codigo_pedido VARCHAR(20) NOT NULL UNIQUE,
    id_usuario BIGINT NOT NULL,
    id_sede INT NOT NULL,
    id_direccion BIGINT NOT NULL,
    estado ENUM('PENDIENTE','APROBADO','EN_PREPARACION','LISTO_PARA_ENTREGA','ASIGNADO','EN_RUTA','ENTREGADO','RECHAZADO','CANCELADO') NOT NULL DEFAULT 'PENDIENTE',
    subtotal DECIMAL(10,2) NOT NULL,
    costo_delivery DECIMAL(10,2) NOT NULL DEFAULT 0,
    descuento DECIMAL(10,2) NOT NULL DEFAULT 0,
    total DECIMAL(10,2) NOT NULL,
    fecha_pedido DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    observaciones VARCHAR(500),
    CONSTRAINT fk_pedido_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario),
    CONSTRAINT fk_pedido_sede FOREIGN KEY (id_sede) REFERENCES sede(id_sede),
    CONSTRAINT fk_pedido_direccion FOREIGN KEY (id_direccion) REFERENCES direccion_cliente(id_direccion),
    CONSTRAINT chk_pedido_montos CHECK (subtotal >= 0 AND costo_delivery >= 0 AND descuento >= 0 AND total >= 0)
);

CREATE TABLE IF NOT EXISTS detalle_pedido (
    id_detalle BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_pedido BIGINT NOT NULL,
    id_producto BIGINT NOT NULL,
    cantidad INT NOT NULL,
    precio_unitario DECIMAL(10,2) NOT NULL,
    subtotal DECIMAL(10,2) NOT NULL,
    observacion VARCHAR(255),
    CONSTRAINT fk_detalle_pedido FOREIGN KEY (id_pedido) REFERENCES pedido(id_pedido),
    CONSTRAINT fk_detalle_producto FOREIGN KEY (id_producto) REFERENCES producto(id_producto),
    CONSTRAINT chk_detalle_cantidad CHECK (cantidad > 0),
    CONSTRAINT chk_detalle_montos CHECK (precio_unitario >= 0 AND subtotal >= 0)
);

CREATE TABLE IF NOT EXISTS pago (
    id_pago BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_pedido BIGINT NOT NULL,
    metodo_pago ENUM('TARJETA','YAPE','PLIN','OTRO') NOT NULL,
    proveedor VARCHAR(80),
    id_transaccion_externa VARCHAR(150),
    monto DECIMAL(10,2) NOT NULL,
    estado ENUM('PENDIENTE','APROBADO','RECHAZADO','REEMBOLSADO') NOT NULL DEFAULT 'PENDIENTE',
    fecha_solicitud DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_confirmacion DATETIME NULL,
    CONSTRAINT fk_pago_pedido FOREIGN KEY (id_pedido) REFERENCES pedido(id_pedido),
    CONSTRAINT chk_pago_monto CHECK (monto >= 0)
);

CREATE TABLE IF NOT EXISTS historial_estado_pedido (
    id_historial BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_pedido BIGINT NOT NULL,
    estado_anterior ENUM('PENDIENTE','APROBADO','EN_PREPARACION','LISTO_PARA_ENTREGA','ASIGNADO','EN_RUTA','ENTREGADO','RECHAZADO','CANCELADO') NULL,
    estado_nuevo ENUM('PENDIENTE','APROBADO','EN_PREPARACION','LISTO_PARA_ENTREGA','ASIGNADO','EN_RUTA','ENTREGADO','RECHAZADO','CANCELADO') NOT NULL,
    id_usuario_responsable BIGINT NULL,
    fecha_hora DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    observacion VARCHAR(500),
    CONSTRAINT fk_historial_pedido FOREIGN KEY (id_pedido) REFERENCES pedido(id_pedido),
    CONSTRAINT fk_historial_usuario FOREIGN KEY (id_usuario_responsable) REFERENCES usuario(id_usuario)
);

CREATE TABLE IF NOT EXISTS reubicacion_pedido (
    id_reubicacion BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_pedido BIGINT NOT NULL,
    id_sede_origen INT NOT NULL,
    id_sede_destino INT NOT NULL,
    motivo VARCHAR(255) NOT NULL,
    estado ENUM('PROPUESTA','ACEPTADA','RECHAZADA') NOT NULL DEFAULT 'PROPUESTA',
    fecha_propuesta DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_respuesta DATETIME NULL,
    CONSTRAINT fk_reubicacion_pedido FOREIGN KEY (id_pedido) REFERENCES pedido(id_pedido),
    CONSTRAINT fk_reubicacion_origen FOREIGN KEY (id_sede_origen) REFERENCES sede(id_sede),
    CONSTRAINT fk_reubicacion_destino FOREIGN KEY (id_sede_destino) REFERENCES sede(id_sede),
    CONSTRAINT chk_reubicacion_sedes CHECK (id_sede_origen <> id_sede_destino)
);

CREATE TABLE IF NOT EXISTS confirmacion_entrega (
    id_confirmacion BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_pedido BIGINT NOT NULL UNIQUE,
    codigo_hash VARCHAR(255) NOT NULL,
    fecha_generacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_validacion DATETIME NULL,
    intentos INT NOT NULL DEFAULT 0,
    validado BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT fk_confirmacion_pedido FOREIGN KEY (id_pedido) REFERENCES pedido(id_pedido)
);

CREATE TABLE IF NOT EXISTS lote_entrega (
    id_lote BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_sede INT NOT NULL,
    id_motorizado BIGINT NOT NULL,
    estado ENUM('ASIGNADO','EN_RUTA','FINALIZADO','CANCELADO') NOT NULL DEFAULT 'ASIGNADO',
    fecha_asignacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_inicio DATETIME NULL,
    fecha_fin DATETIME NULL,
    CONSTRAINT fk_lote_sede FOREIGN KEY (id_sede) REFERENCES sede(id_sede),
    CONSTRAINT fk_lote_motorizado FOREIGN KEY (id_motorizado) REFERENCES empleado(id_empleado)
);

CREATE TABLE IF NOT EXISTS lote_pedido (
    id_lote BIGINT NOT NULL,
    id_pedido BIGINT NOT NULL,
    orden_entrega INT NOT NULL,
    fecha_entrega DATETIME NULL,
    PRIMARY KEY (id_lote,id_pedido),
    CONSTRAINT fk_lote_pedido_lote FOREIGN KEY (id_lote) REFERENCES lote_entrega(id_lote),
    CONSTRAINT fk_lote_pedido_pedido FOREIGN KEY (id_pedido) REFERENCES pedido(id_pedido),
    CONSTRAINT uq_lote_orden UNIQUE (id_lote,orden_entrega),
    CONSTRAINT chk_orden_entrega CHECK (orden_entrega > 0)
);

CREATE TABLE IF NOT EXISTS ubicacion_motorizado (
    id_ubicacion BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_lote BIGINT NOT NULL,
    latitud DECIMAL(10,7) NOT NULL,
    longitud DECIMAL(10,7) NOT NULL,
    fecha_hora DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_ubicacion_lote FOREIGN KEY (id_lote) REFERENCES lote_entrega(id_lote)
);

CREATE TABLE IF NOT EXISTS reserva (
    id_reserva BIGINT AUTO_INCREMENT PRIMARY KEY,
    codigo_reserva VARCHAR(20) NOT NULL UNIQUE,
    id_usuario BIGINT NOT NULL,
    id_sede INT NOT NULL,
    cantidad_personas INT NOT NULL,
    inicio_reserva DATETIME NOT NULL,
    fin_reserva DATETIME NOT NULL,
    estado ENUM('RESERVADA','EN_MESA','FINALIZADA','CANCELADA','NO_ASISTIO') NOT NULL DEFAULT 'RESERVADA',
    fecha_creacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_llegada DATETIME NULL,
    fecha_finalizacion DATETIME NULL,
    CONSTRAINT fk_reserva_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario),
    CONSTRAINT fk_reserva_sede FOREIGN KEY (id_sede) REFERENCES sede(id_sede),
    CONSTRAINT chk_reserva_personas CHECK (cantidad_personas > 0),
    CONSTRAINT chk_reserva_horario CHECK (TIMESTAMPDIFF(MINUTE,inicio_reserva,fin_reserva)=60)
);

CREATE TABLE IF NOT EXISTS historial_estado_reserva (
    id_historial_reserva BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_reserva BIGINT NOT NULL,
    estado_anterior ENUM('RESERVADA','EN_MESA','FINALIZADA','CANCELADA','NO_ASISTIO') NULL,
    estado_nuevo ENUM('RESERVADA','EN_MESA','FINALIZADA','CANCELADA','NO_ASISTIO') NOT NULL,
    id_usuario_responsable BIGINT NULL,
    fecha_hora DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    observacion VARCHAR(500),
    CONSTRAINT fk_historial_reserva FOREIGN KEY (id_reserva) REFERENCES reserva(id_reserva),
    CONSTRAINT fk_historial_reserva_usuario FOREIGN KEY (id_usuario_responsable) REFERENCES usuario(id_usuario)
);

CREATE TABLE IF NOT EXISTS reubicacion_reserva (
    id_reubicacion_reserva BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_reserva BIGINT NOT NULL,
    id_sede_origen INT NOT NULL,
    id_sede_destino INT NOT NULL,
    motivo VARCHAR(255) NOT NULL,
    estado ENUM('PROPUESTA','ACEPTADA','RECHAZADA') NOT NULL DEFAULT 'PROPUESTA',
    fecha_propuesta DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_respuesta DATETIME NULL,
    CONSTRAINT fk_reubicacion_reserva FOREIGN KEY (id_reserva) REFERENCES reserva(id_reserva),
    CONSTRAINT fk_reubicacion_reserva_origen FOREIGN KEY (id_sede_origen) REFERENCES sede(id_sede),
    CONSTRAINT fk_reubicacion_reserva_destino FOREIGN KEY (id_sede_destino) REFERENCES sede(id_sede),
    CONSTRAINT chk_reubicacion_reserva_sedes CHECK (id_sede_origen <> id_sede_destino)
);

CREATE TABLE IF NOT EXISTS calificacion (
    id_calificacion BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_pedido BIGINT NOT NULL UNIQUE,
    puntuacion TINYINT NOT NULL,
    comentario VARCHAR(500),
    fecha_calificacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_calificacion_pedido FOREIGN KEY (id_pedido) REFERENCES pedido(id_pedido),
    CONSTRAINT chk_calificacion_puntuacion CHECK (puntuacion BETWEEN 1 AND 5)
);

CREATE TABLE IF NOT EXISTS incidencia (
    id_incidencia BIGINT AUTO_INCREMENT PRIMARY KEY,
    id_usuario BIGINT NOT NULL,
    id_pedido BIGINT NULL,
    tipo ENUM('DEMORA','PEDIDO_INCOMPLETO','PRODUCTO_INCORRECTO','PROBLEMA_PAGO','PROBLEMA_ENTREGA','OTRO') NOT NULL,
    descripcion VARCHAR(1000) NOT NULL,
    estado ENUM('ABIERTA','EN_REVISION','RESUELTA','CERRADA') NOT NULL DEFAULT 'ABIERTA',
    fecha_creacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fecha_resolucion DATETIME NULL,
    CONSTRAINT fk_incidencia_usuario FOREIGN KEY (id_usuario) REFERENCES usuario(id_usuario),
    CONSTRAINT fk_incidencia_pedido FOREIGN KEY (id_pedido) REFERENCES pedido(id_pedido)
);

CREATE INDEX idx_pedido_sede_fecha ON pedido(id_sede,fecha_pedido);
CREATE INDEX idx_pedido_sede_estado ON pedido(id_sede,estado);
CREATE INDEX idx_reserva_sede_inicio ON reserva(id_sede,inicio_reserva);
CREATE INDEX idx_reserva_sede_estado ON reserva(id_sede,estado);
CREATE INDEX idx_historial_pedido_fecha ON historial_estado_pedido(id_pedido,fecha_hora);
CREATE INDEX idx_ubicacion_lote_fecha ON ubicacion_motorizado(id_lote,fecha_hora);
