import { Global, Module } from '@nestjs/common';
import { FirebaseAdminService } from './firebase/firebase-admin.service';
import { TtlCacheService } from './cache/ttl-cache.service';
import { StorageService } from './storage/storage.service';

@Global()
@Module({
  providers: [FirebaseAdminService, TtlCacheService, StorageService],
  exports: [FirebaseAdminService, TtlCacheService, StorageService],
})
export class InfrastructureModule {}
