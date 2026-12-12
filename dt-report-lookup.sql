-- =====================================================================================================================
-- RUN ONCE in the Supabase SQL Editor of the DT COMPLAINT REPORT app (project vdtjjuyhpvhcjxckwkzf - NOT in the TF-Tracker projects).
-- TF-Tracker's Data Sheet sends the complaint numbers it shows; this answers only those complaints (latest 1912 line of each, a CLOSED line wins
-- inside a day, like the DT app) plus the status the workshop picked in DT Pendency.  It only READS the table dt_kv.  Safe to run again.
-- Without this function the tracker still works, but it has to download the last 45 days of reports (slower on a phone).
-- =====================================================================================================================
create or replace function public.dt_lookup(p_keys text[]) returns jsonb
language sql stable set search_path = public as $$
  with keys as (select distinct k from unnest(coalesce(p_keys, '{}'::text[])) k where k ~ '^\d{11}$' limit 3000),
  lines as (
    select coalesce(nullif(e->>'k', ''), regexp_replace(upper(e->>'n'), '\D', '', 'g')) as key, substr(d.k, 6) as day,
           (upper(coalesce(e->>'s', '')) ~ 'CLOS|RESOLV|COMPLET|DISPOS' or coalesce(e->>'cl', '') not in ('', 'null')) as closed,
           g.pri, e || jsonb_build_object('_day', substr(d.k, 6), '_typ', case when g.pri = 1 then 'DT' else 'OTHER' end) as c
      from public.dt_kv d
      cross join lateral (values (1, d.v->'rows'), (2, d.v->'ns'), (2, d.v->'ot')) g(pri, arr)
      cross join lateral jsonb_array_elements(case when jsonb_typeof(g.arr) = 'array' then g.arr else '[]'::jsonb end) e
     where d.k ~ '^dt_r_\d{4}-\d{2}-\d{2}$'
       and coalesce(nullif(e->>'k', ''), regexp_replace(upper(e->>'n'), '\D', '', 'g')) in (select k from keys)
  ),
  best as (select distinct on (key) key, c from lines order by key, pri, day desc, closed desc)
  select jsonb_build_object(
    'rows', coalesce((select jsonb_object_agg(key, c) from best), '{}'::jsonb),
    'ov',   coalesce((select jsonb_object_agg(x.key, x.value) from public.dt_kv d, jsonb_each(d.v) x
                       where d.k = 'dt_dp_x' and jsonb_typeof(d.v) = 'object' and x.key in (select k from keys)), '{}'::jsonb))
$$;
grant execute on function public.dt_lookup(text[]) to anon, authenticated;
notify pgrst, 'reload schema';
