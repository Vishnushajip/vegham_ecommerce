import { Injectable, OnModuleInit } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as admin from 'firebase-admin';

@Injectable()
export class FirebaseAdminService implements OnModuleInit {
  private app!: admin.app.App;

  constructor(private readonly configService: ConfigService) {}

  onModuleInit(): void {
    this.ensureInitialized();
  }

  ensureInitialized(): admin.app.App {
    if (this.app) {
      return this.app;
    }
    if (admin.apps.length > 0 && admin.apps[0]) {
      this.app = admin.apps[0];
      return this.app;
    }
    const projectId = this.configService.get<string>('firebaseProjectId');
    const storageBucket = this.configService.get<string>('firebaseStorageBucket');
    this.app = admin.initializeApp({
      projectId,
      storageBucket,
    });
    return this.app;
  }

  get auth(): admin.auth.Auth {
    return this.ensureInitialized().auth();
  }

  get firestore(): admin.firestore.Firestore {
    return this.ensureInitialized().firestore();
  }

  get storage(): admin.storage.Storage {
    return this.ensureInitialized().storage();
  }

  get bucket() {
    const storageBucket = this.configService.get<string>('firebaseStorageBucket');
    return this.storage.bucket(storageBucket);
  }
}
