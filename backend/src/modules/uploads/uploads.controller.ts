import {
  Body,
  Controller,
  Get,
  HttpStatus,
  Post,
  Query,
  Res,
} from '@nestjs/common';
import { IsIn, IsNotEmpty, IsString } from 'class-validator';
import { Response } from 'express';
import { StorageService } from '../../infrastructure/storage/storage.service';
import { CurrentUser, Public } from '../../common/decorators/auth.decorators';
import { AuthUser } from '../../common/types/api.types';
import { AppException } from '../../common/utils/helpers';

export class UploadImageDto {
  @IsIn(['shops', 'products'])
  folder!: 'shops' | 'products';

  @IsString()
  @IsNotEmpty()
  base64Data!: string;
}

@Controller('uploads')
export class UploadsController {
  constructor(private readonly storageService: StorageService) {}

  @Post('image')
  async uploadImage(
    @CurrentUser() user: AuthUser,
    @Body() dto: UploadImageDto,
  ) {
    const cleaned = dto.base64Data.includes(',')
      ? dto.base64Data.split(',')[1]
      : dto.base64Data;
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
    res.setHeader('Cache-Control', 'public, max-age=86400');
    res.send(buffer);
  }
}
