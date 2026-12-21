import {
  CallHandler,
  ExecutionContext,
  Injectable,
  Logger,
  NestInterceptor,
} from '@nestjs/common';
import { Request, Response } from 'express';
import { randomUUID } from 'crypto';
import { Observable } from 'rxjs';
import { finalize } from 'rxjs/operators';

interface RequestWithMeta extends Request {
  requestId?: string;
}

@Injectable()
export class RequestLoggingInterceptor implements NestInterceptor {
  private readonly logger = new Logger('HTTP');

  intercept(context: ExecutionContext, next: CallHandler): Observable<unknown> {
    const http = context.switchToHttp();
    const request = http.getRequest<RequestWithMeta>();
    const response = http.getResponse<Response>();
    const headerId = request.headers['x-request-id'];
    const requestId =
      typeof headerId === 'string' && headerId.length > 0
        ? headerId
        : randomUUID();
    request.requestId = requestId;
    response.setHeader('X-Request-Id', requestId);

    const startTime = Date.now();
    return next.handle().pipe(
      finalize(() => {
        const durationMs = Date.now() - startTime;
        this.logger.log(
          JSON.stringify({
            requestId,
            method: request.method,
            path: request.originalUrl ?? request.url,
            status: response.statusCode,
            durationMs,
          }),
        );
      }),
    );
  }
}
