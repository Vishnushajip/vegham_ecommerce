import { Injectable, HttpStatus } from '@nestjs/common';
import { randomUUID } from 'crypto';
import { FirebaseAdminService } from '../firebase/firebase-admin.service';
import {
  ALLOWED_IMAGE_MIME_TYPES,
  MAX_UPLOAD_BYTES,
} from '../../common/constants/domain.constants';
import { AppException, detectImageMimeType } from '../../common/utils/helpers';

const MIME_TO_EXT: Record<string, string> = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/webp': 'webp',
};

@Injectable()
export class StorageService {
  constructor(private readonly firebase: FirebaseAdminService) {}

  async uploadImage(
    folder: 'shops' | 'products',
    ownerSegment: string,
    buffer: Buffer,
  ): Promise<{ path: string; mimeType: string; size: number }> {
    if (!buffer || buffer.length === 0) {
      throw new AppException(
        'EMPTY_FILE',
        'Image file is empty.',
        HttpStatus.BAD_REQUEST,
      );
    }
    if (buffer.length > MAX_UPLOAD_BYTES) {
      throw new AppException(
        'FILE_TOO_LARGE',
        'Image exceeds maximum allowed size of 5 MB.',
        HttpStatus.PAYLOAD_TOO_LARGE,
      );
    }
    const mimeType = detectImageMimeType(buffer);
    if (
      !mimeType ||
      !(ALLOWED_IMAGE_MIME_TYPES as readonly string[]).includes(mimeType)
    ) {
      throw new AppException(
        'INVALID_FILE_TYPE',
        'Only JPEG, PNG, and WebP images are allowed.',
        HttpStatus.BAD_REQUEST,
      );
    }
    const ext = MIME_TO_EXT[mimeType] ?? 'jpg';
    const sanitizedOwner = ownerSegment.replace(/[^a-zA-Z0-9_-]/g, '');
    const filePath = `${folder}/${sanitizedOwner}/${randomUUID()}.${ext}`;
    const file = this.firebase.bucket.file(filePath);
    await file.save(buffer, {
      contentType: mimeType,
      resumable: false,
      metadata: {
        cacheControl: 'public, max-age=86400',
      },
    });
    return { path: filePath, mimeType, size: buffer.length };
  }

  async downloadFile(
    filePath: string,
  ): Promise<{ buffer: Buffer; contentType: string }> {
    if (
      !filePath ||
      filePath.includes('..') ||
      (!filePath.startsWith('shops/') && !filePath.startsWith('products/'))
    ) {
      throw new AppException(
        'INVALID_FILE_PATH',
        'Invalid file path.',
        HttpStatus.BAD_REQUEST,
      );
    }
    const file = this.firebase.bucket.file(filePath);
    const [exists] = await file.exists();
    if (!exists) {
      throw new AppException(
        'FILE_NOT_FOUND',
        'Image not found.',
        HttpStatus.NOT_FOUND,
      );
    }
    const [metadata] = await file.getMetadata();
    const [buffer] = await file.download();
    return {
      buffer,
      contentType: metadata.contentType ?? 'application/octet-stream',
    };
  }

  async deleteFile(filePath: string | null | undefined): Promise<void> {
    if (!filePath || filePath.includes('..')) {
      return;
    }
    try {
      const file = this.firebase.bucket.file(filePath);
      await file.delete({ ignoreNotFound: true });
    } catch {
      return;
    }
  }
}
