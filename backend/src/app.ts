import cors from 'cors';
import dotenv from 'dotenv';
import express from 'express';
import http from 'http';
import { initWebSocketServer } from './lib/ws';
import { alertsRoutes } from './routes/alerts.routes';
import { checkinRoutes } from './routes/checkin.routes';
import { demoRoutes } from './routes/demo.routes';
import { eldersRoutes } from './routes/elders.routes';
import { rosterRoutes } from './routes/roster.routes';
import { startCronJobs } from './services/cron.service';
import { getMqttStatus, startMqttClient } from './services/mqtt.service';

dotenv.config();

const app = express();
const port = Number(process.env.PORT ?? 3000);

app.use(
  cors({
    origin: '*',
    allowedHeaders: ['Content-Type', 'Authorization', 'x-demo-user-id', 'x-demo-role'],
  }),
);
app.use(express.json());

app.get('/api/v1/health', (_req, res) => {
  res.json({
    status: 'ok',
    service: 'elderly-backend',
    mqtt: getMqttStatus(),
    disclaimer: 'Sistem pemantauan komunitas dan peringatan dini non-diagnostik.',
  });
});

app.use('/api/v1/demo', demoRoutes);
app.use('/api/v1/elders', eldersRoutes);
app.use('/api/v1/elders', checkinRoutes);
app.use('/api/v1/checkin', checkinRoutes);
app.use('/api/v1/alerts', alertsRoutes);
app.use('/api/v1/roster', rosterRoutes);

const server = http.createServer(app);
initWebSocketServer(server);
startMqttClient();
startCronJobs();

server.listen(port, '0.0.0.0', () => {
  console.log(`Elderly backend & WebSocket berjalan di http://0.0.0.0:${port}`);
});

export default app;
