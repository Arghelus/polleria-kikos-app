import cors from 'cors';
import express from 'express';
import { checkDatabase } from './config/database';
import { env } from './config/env';
import { errorHandler, notFound } from './middlewares/error.middleware';
import authRoutes from './modules/auth/auth.routes';
import addressRoutes from './modules/addresses/address.routes';
import dashboardRoutes from './modules/dashboard/dashboard.routes';
import deliveryRoutes from './modules/delivery/delivery.routes';
import feedbackRoutes from './modules/feedback/feedback.routes';
import orderRoutes from './modules/orders/order.routes';
import paymentRoutes from './modules/payments/payment.routes';
import productRoutes from './modules/products/product.routes';
import reservationRoutes from './modules/reservations/reservation.routes';
import sedeRoutes from './modules/sedes/sede.routes';
import userRoutes from './modules/users/user.routes';

const app = express();
const allowAnyOrigin = env.corsOrigins.includes('*');
app.disable('x-powered-by');
app.use(cors({
  origin(origin, callback) {
    if (!origin || allowAnyOrigin || env.corsOrigins.includes(origin)) return callback(null, true);
    callback(new Error('Origen no permitido por CORS'));
  },
}));
app.use(express.json({ limit: '1mb' }));

app.get('/api/health', async (_req, res) => {
  try {
    await checkDatabase();
    res.json({ ok: true, mensaje: "Kiko's API y MySQL funcionando", database: 'online', fecha: new Date().toISOString() });
  } catch {
    res.status(503).json({ ok: false, mensaje: 'API activa, base de datos no disponible', database: 'offline' });
  }
});

app.use('/api/auth', authRoutes);
app.use('/api/direcciones', addressRoutes);
app.use('/api/sedes', sedeRoutes);
app.use('/api/productos', productRoutes);
app.use('/api/pedidos', orderRoutes);
app.use('/api/pagos', paymentRoutes);
app.use('/api/reservas', reservationRoutes);
app.use('/api/delivery', deliveryRoutes);
app.use('/api/feedback', feedbackRoutes);
app.use('/api/dashboard', dashboardRoutes);
app.use('/api/usuarios', userRoutes);
app.use(notFound);
app.use(errorHandler);

export default app;
