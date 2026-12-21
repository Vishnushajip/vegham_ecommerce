import {
  CallHandler,
  ExecutionContext,
  Injectable,
  NestInterceptor,
} from '@nestjs/common';
import { Observable } from 'rxjs';
import { map } from 'rxjs/operators';

@Injectable()
export class ResponseInterceptor<T> implements NestInterceptor<T, unknown> {
  intercept(
    _context: ExecutionContext,
    next: CallHandler<T>,
  ): Observable<unknown> {
    return next.handle().pipe(
      map((payload: unknown) => {
        if (
          payload !== null &&
          typeof payload === 'object' &&
          'success' in payload
        ) {
          return payload;
        }
        if (
          payload !== null &&
          typeof payload === 'object' &&
          'items' in payload &&
          'hasMore' in payload &&
          'nextCursor' in payload
        ) {
          const paginated = payload as {
            items: unknown[];
            nextCursor: string | null;
            hasMore: boolean;
            message?: string;
          };
          return {
            success: true,
            data: paginated.items,
            pagination: {
              nextCursor: paginated.nextCursor,
              hasMore: paginated.hasMore,
            },
            message: paginated.message ?? 'Success',
          };
        }
        return {
          success: true,
          data: payload,
          message: 'Success',
        };
      }),
    );
  }
}
