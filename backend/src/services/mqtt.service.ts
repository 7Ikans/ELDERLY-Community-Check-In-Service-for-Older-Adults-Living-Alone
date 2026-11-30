import mqtt from 'mqtt';
import { TelemetryProcessor } from './telemetry.service';

const client = mqtt.connect(process.env.MQTT_URL!, {
  protocol: 'mqtts', // Menggunakan TLS
  port: 8883
});

client.on('connect', () => {
  console.log('[MQTT] Terhubung ke Broker');
  client.subscribe('lansia/+/telemetry');
});

client.on('message', (topic, message) => {
  const data = JSON.parse(message.toString());
  TelemetryProcessor.process(data);
});
