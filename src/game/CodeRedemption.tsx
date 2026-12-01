import { useState } from 'react';
import { useServerFn } from '@tanstack/react-start';
import { KeyRound, ArrowRight } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Input } from '@/components/ui/input';
import { redeemGameCode } from '@/lib/redemption.functions';
import { grantPariah, PARIAH_RECOGNITION } from './pariah-unlock';
import { pushSave } from './cloud';

export function CodeRedemption({ onUnlock }: { onUnlock: () => void }) {
  const redeem = useServerFn(redeemGameCode);
  const [code, setCode] = useState('');
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState('');
  return <form className="mt-8 mb-8 w-full max-w-xl border-t border-border pt-5" onSubmit={async event => {
    event.preventDefault(); if (busy || !code) return;
    setBusy(true); setMessage('');
    try { const result = await redeem({ data: { code } }); setCode('');
      if (result.unlocked) { grantPariah(); onUnlock(); setMessage(PARIAH_RECOGNITION); void pushSave(); }
      else setMessage(result.available ? 'El código no responde.' : 'El canje no está disponible en este momento.');
    } catch { setCode(''); setMessage('No se pudo comprobar el código. Inténtalo de nuevo.'); }
    finally { setBusy(false); }
  }}>
    <label htmlFor="game-code" className="title-gothic text-primary flex items-center gap-2"><KeyRound className="size-4" /> Códigos</label>
    <div className="flex gap-2 mt-3"><Input id="game-code" type="password" autoComplete="off" maxLength={100} value={code} onChange={e => setCode(e.target.value)} disabled={busy} />
      <Button type="submit" variant="outline" disabled={busy || !code}>{busy ? 'Comprobando…' : 'Canjear'} <ArrowRight className="size-4" /></Button></div>
    <p role="status" className="text-sm text-muted-foreground mt-3">{message}</p>
  </form>;
}