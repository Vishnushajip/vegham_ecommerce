import 'reflect-metadata';
import { createConfiguredExpressApp } from './bootstrap';
import { loadAppConfig } from './config/app.config';

async function bootstrapLocal(): Promise<void> {
  const config = loadAppConfig();
  const expressApp = await createConfiguredExpressApp();
  expressApp.listen(config.port, () => {
    console.log(`Vegham API listening on http://localhost:${config.port}/api/${config.apiVersion}`);
  });
}

void bootstrapLocal();
