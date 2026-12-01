CREATE OR REPLACE FUNCTION public.mp_record_match(payload jsonb) RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path=public AS $$
DECLARE r jsonb; inserted uuid; uid uuid; it jsonb;
BEGIN
INSERT INTO public.mp_matches(id,room_code,mode,difficulty,outcome,floors,players,started_at,ended_at) VALUES((payload->>'id')::uuid,left(payload->>'code',12),left(payload->>'mode',16),left(coalesce(payload->>'difficulty','normal'),16),left(payload->>'outcome',16),coalesce((payload->>'floors')::int,1),jsonb_array_length(payload->'rows'),to_timestamp(coalesce((payload->>'startedAt')::double precision,extract(epoch from now())*1000)/1000.0),now()) ON CONFLICT(id) DO NOTHING RETURNING id INTO inserted;
IF inserted IS NULL THEN RETURN false; END IF;
FOR r IN SELECT * FROM jsonb_array_elements(payload->'rows') LOOP
uid:=NULLIF(r->>'userId','')::uuid;
INSERT INTO public.mp_results(match_id,user_id,name,class_id,role,role2,place,score,gold,outcome,title,title_meaning,stats) VALUES(inserted,uid,left(r->>'name',24),left(coalesce(r->>'clsId',''),32),left(coalesce(r->>'role',''),16),left(coalesce(r->>'role2',''),16),(r->>'place')::int,greatest(0,(r->>'score')::int),greatest(0,(r->>'gold')::int),left(coalesce(r->>'outcome',''),16),left(coalesce(r->'title'->>'name',''),60),left(coalesce(r->'title'->>'meaning',''),200),coalesce(r->'stats','{}'::jsonb));
IF uid IS NOT NULL THEN
INSERT INTO public.mp_profiles AS p(user_id,name,matches,wins,podiums,victories,defeats,best_score,total_score,gold,kills,pvp_kills,betrayals,revives,healing,updated_at) VALUES(uid,left(r->>'name',24),1,CASE WHEN (r->>'place')::int=1 THEN 1 ELSE 0 END,CASE WHEN (r->>'place')::int<=3 THEN 1 ELSE 0 END,CASE WHEN payload->>'outcome'='victory' THEN 1 ELSE 0 END,CASE WHEN payload->>'outcome'='victory' THEN 0 ELSE 1 END,greatest(0,(r->>'score')::int),greatest(0,(r->>'score')::int),greatest(0,(r->>'gold')::int),coalesce((r->'stats'->>'kills')::numeric,0)::int,coalesce((r->'stats'->>'pvpKills')::numeric,0)::int,coalesce((r->'stats'->>'betrayals')::numeric,0)::int,coalesce((r->'stats'->>'revives')::numeric,0)::int,coalesce((r->'stats'->>'healing')::numeric,0)::int,now())
ON CONFLICT(user_id) DO UPDATE SET name=excluded.name,matches=p.matches+1,wins=p.wins+excluded.wins,podiums=p.podiums+excluded.podiums,victories=p.victories+excluded.victories,defeats=p.defeats+excluded.defeats,best_score=greatest(p.best_score,excluded.best_score),total_score=p.total_score+excluded.total_score,gold=p.gold+excluded.gold,kills=p.kills+excluded.kills,pvp_kills=p.pvp_kills+excluded.pvp_kills,betrayals=p.betrayals+excluded.betrayals,revives=p.revives+excluded.revives,healing=p.healing+excluded.healing,updated_at=now();
FOR it IN SELECT * FROM jsonb_array_elements(coalesce(r->'items','[]'::jsonb)) LIMIT 6 LOOP INSERT INTO public.mp_vault(user_id,match_id,item) VALUES(uid,inserted,it); END LOOP;
END IF;
END LOOP;
RETURN true;
END $$;
REVOKE ALL ON FUNCTION public.mp_record_match(jsonb) FROM public,anon,authenticated; GRANT EXECUTE ON FUNCTION public.mp_record_match(jsonb) TO service_role;