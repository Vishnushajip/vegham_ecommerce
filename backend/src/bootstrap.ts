import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { ExpressAdapter } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import compression from 'compression';
import express, { Express } from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';
import { AppModule } from './app.module';
import { loadAppConfig } from './config/app.config';
import { loadServerKeyPair } from './common/security/payload-crypto';
import { createPayloadEncryptionMiddleware } from './common/security/payload-encryption.middleware';

export async function createConfiguredExpressApp(): Promise<Express> {
  const config = loadAppConfig();
  const expressApp = express();

  expressApp.set('trust proxy', config.trustProxy);
  expressApp.disable('x-powered-by');
  expressApp.use(
    helmet({
      crossOriginResourcePolicy: { policy: 'cross-origin' },
    }),
  );
  expressApp.use(compression());
  expressApp.use('/api/v1/uploads', express.json({ limit: '10mb' }));
  expressApp.use(express.json({ limit: '256kb' }));
  expressApp.use(express.urlencoded({ extended: true, limit: '64kb' }));

  if (config.nodeEnv === 'production' && !config.encryptionPrivateKey) {
    throw new Error('API_ENCRYPTION_PRIVATE_KEY is required in production.');
  }
  const serverKey = loadServerKeyPair(config.encryptionPrivateKey);

  const globalLimiter = rateLimit({
    windowMs: config.rateLimitWindowMs,
    max: config.rateLimitMaxGlobal,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
      success: false,
      message: 'Too many requests. Please try again shortly.',
      errorCode: 'RATE_LIMITED',
      requestId: 'rate-limit',
    },
  });

  const authLimiter = rateLimit({
    windowMs: config.rateLimitWindowMs,
    max: config.rateLimitMaxAuth,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
      success: false,
      message: 'Too many authentication requests. Please slow down.',
      errorCode: 'RATE_LIMITED',
      requestId: 'auth-rate-limit',
    },
  });

  const uploadLimiter = rateLimit({
    windowMs: config.rateLimitWindowMs,
    max: config.rateLimitMaxUpload,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
      success: false,
      message: 'Upload rate limit exceeded. Please try again shortly.',
      errorCode: 'RATE_LIMITED',
      requestId: 'upload-rate-limit',
    },
  });

  expressApp.use('/api/v1/auth', authLimiter);
  expressApp.use('/api/v1/uploads', uploadLimiter);
  expressApp.use('/api/v1', globalLimiter);

  expressApp.get('/api/v1/security/handshake', (req, res) => {
    const origin = req.headers.origin;
    if (
      origin &&
      (config.allowedOrigins.includes(origin) ||
        /^http:\/\/(localhost|127\.0\.0\.1):\d+$/.test(origin))
    ) {
      res.setHeader('Access-Control-Allow-Origin', origin);
      res.setHeader('Access-Control-Allow-Credentials', 'true');
      res.setHeader('Vary', 'Origin');
    }
    res.setHeader('Cache-Control', 'no-store');
    res.json({
      success: true,
      data: {
        keyId: serverKey.keyId,
        publicKey: serverKey.publicKeyRaw.toString('base64url'),
        algorithm: 'X25519+HKDF-SHA256+AES-256-GCM',
      },
      message: 'Success',
    });
  });

  expressApp.use(
    '/api/v1',
    createPayloadEncryptionMiddleware({
      serverKey,
      enforce: config.enforceEncryption,
      maxSkewMs: config.maxRequestSkewMs,
      exemptPrefixes: [
        '/api/v1/security/handshake',
        '/api/v1/health',
        '/api/v1/uploads/file',
        '/api/v1/docs',
      ],
    }),
  );

  const app = await NestFactory.create(
    AppModule,
    new ExpressAdapter(expressApp),
    { logger: ['error', 'warn', 'log'] },
  );

  app.setGlobalPrefix(`api/${config.apiVersion}`);

  app.enableCors({
    origin: (
      origin: string | undefined,
      callback: (err: Error | null, allow?: boolean) => void,
    ) => {
      if (!origin) {
        callback(null, true);
        return;
      }
      if (
        config.allowedOrigins.includes(origin) ||
        /^http:\/\/(localhost|127\.0\.0\.1):\d+$/.test(origin)
      ) {
        callback(null, true);
        return;
      }
      callback(null, false);
    },
    credentials: true,
    methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
    allowedHeaders: [
      'Content-Type',
      'Authorization',
      'X-Request-Id',
      'X-Client-Key',
      'X-Key-Id',
      'X-Timestamp',
      'X-Auth-Token',
      'X-View-Session',
    ],
    exposedHeaders: ['X-Encrypted', 'X-Request-Id', 'Retry-After'],
    maxAge: 600,
  });

  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
      transformOptions: { enableImplicitConversion: true },
    }),
  );

  if (config.nodeEnv !== 'production') {
    const swaggerConfig = new DocumentBuilder()
      .setTitle('Vegham Delivery API')
      .setDescription('Admin Panel & Shop Owner Portal API')
      .setVersion('1.0')
      .addBearerAuth()
      .build();
    const document = SwaggerModule.createDocument(app, swaggerConfig);
    SwaggerModule.setup('api/v1/docs', app, document);
  }

  await app.init();
  return expressApp;
}
