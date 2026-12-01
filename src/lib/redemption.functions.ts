import { createServerFn } from '@tanstack/react-start';
import { z } from 'zod';

/** Convenience unlock, not an authorization grant or a paid entitlement. */
export const redeemGameCode = createServerFn({ method: 'POST' })
  .inputValidator((input: unknown) => z.object({ code: z.string().min(1).max(100) }).parse(input))
  .handler(async ({ data }) => {
    const expected = process.env['PARIAH_REDEMPTION_CODE'];
    if (!expected) return { unlocked: false, available: false };
    return { unlocked: data.code === expected, available: true };
  });