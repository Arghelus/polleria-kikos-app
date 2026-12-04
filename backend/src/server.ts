import { env, validateEnv } from './config/env';
import app from './app';
import { reservationRepository } from './modules/reservations/reservation.repository';

validateEnv();

app.listen(env.port, '0.0.0.0', () => console.log(`Servidor de Kiko's disponible en http://localhost:${env.port}`));

setInterval(() => {
  reservationRepository.markNoShows(env.reservationToleranceMinutes).catch((error) => console.error('No-show scheduler:', error));
}, 60_000).unref();
