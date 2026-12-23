import {
  Body,
  Controller,
  Get,
  HttpStatus,
  Post,
  Query,
  Res,
} from '@nestjs/common';
import { IsIn, IsNotEmpty, IsString, MaxLength } from 'class-validator';
import { Response } from 'express';
import { StorageService } from '../../infrastructure/storage/storage.service';
import { CurrentUser, Public, RequireAccess } from '../../common/decorators/auth.decorators';
import { AuthUser } from '../../common/types/api.types';
import { AppException } from '../../common/utils/helpers';

export class UploadImageDto {
  @IsIn(['shops', 'products'])
  folder!: 'shops' | 'products';

  @IsString()
  @IsNotEmpty()
  @MaxLength(8_000_000)
  base64Data!: string;
}

@Controller('uploads')
export class UploadsController {
  constructor(private readonly storageService: StorageService) {}

  @RequireAccess({
    platform: ['shops.create', 'shops.edit', 'products.create', 'products.edit'],
    shop: ['settings.edit', 'products.create', 'products.edit'],
  })
  @Post('image')
  async uploadImage(
    @CurrentUser() user: AuthUser,
    @Body() dto: UploadImageDto,
  ) {
    const cleaned = dto.base64Data.replace(/^data:image\/[a-z+]+;base64,/, '');
    if (!/^[A-Za-z0-9+/]+={0,2}$/.test(cleaned)) {
      throw new AppException(
        'INVALID_IMAGE_DATA',
        'Invalid base64 image payload.',
        HttpStatus.BAD_REQUEST,
      );
    }
    const buffer = Buffer.from(cleaned, 'base64');
    if (buffer.length === 0) {
      throw new AppException(
        'INVALID_IMAGE_DATA',
        'Invalid base64 image payload.',
        HttpStatus.BAD_REQUEST,
      );
    }
    const ownerSegment =
      dto.folder === 'products' && user.shopId ? user.shopId : user.uid;
    const uploaded = await this.storageService.uploadImage(
      dto.folder,
      ownerSegment,
      buffer,
    );
    return {
      path: uploaded.path,
      mimeType: uploaded.mimeType,
      size: uploaded.size,
      url: `/api/v1/uploads/file?path=${encodeURIComponent(uploaded.path)}`,
    };
  }

  @Public()
  @Get('file')
  async getFile(@Query('path') filePath: string, @Res() res: Response) {
    const { buffer, contentType } =
      await this.storageService.downloadFile(filePath);
    res.setHeader('Content-Type', contentType);
    res.setHeader('Cache-Control', 'public, max-age=86400, immutable');
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('Content-Security-Policy', "default-src 'none'; sandbox");
    res.setHeader('Cross-Origin-Resource-Policy', 'same-origin');
    res.send(buffer);
  }
}
