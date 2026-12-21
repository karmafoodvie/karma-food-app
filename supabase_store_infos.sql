-- Filiale & Zugänge (21.12.26): Infos je Standort, Codes geschützt.
-- Tabelle ist für anon/authenticated komplett gesperrt. Zugriff nur über die Funktionen unten.
-- Daten (Codes, WLAN, ...) NICHT in dieses Skript schreiben, sondern per SQL-Editor/App eintragen.
create table if not exists public.store_infos (
  id bigint generated always as identity primary key,
  store_id text not null,
  bereich text not null check (bereich in ('filiale','ort','zugang')),
  icon text,
  label text not null,
  wert text,
  hinweis text,
  geheim boolean not null default false,
  sort_order int not null default 0,
  aktualisiert_am timestamptz not null default now()
);
create index if not exists store_infos_store_idx on public.store_infos(store_id, bereich, sort_order);
alter table public.store_infos enable row level security;
revoke all on table public.store_infos from anon, authenticated;
revoke all on sequence public.store_infos_id_seq from anon, authenticated;

-- Infos ohne Geheimnisse (bei geheimen Zeilen kommt wert = null, damit die App eine verdeckte Karte zeigt)
create or replace function public.store_infos_lesen(p_store text)
returns table(id bigint, bereich text, icon text, label text, wert text, hinweis text, geheim boolean, sort_order int)
language sql security definer set search_path = public as $$
  select i.id, i.bereich, i.icon, i.label, case when i.geheim then null else i.wert end, i.hinweis, i.geheim, i.sort_order
  from store_infos i where i.store_id = p_store order by i.bereich, i.sort_order, i.id
$$;

-- Geheime Werte: nur mit Organisations-Sitzung ODER mit dem PIN dieser Filiale (mit Bremse bei Fehlversuchen)
create or replace function public.store_geheimnisse_lesen(p_store text, p_pin text default null, p_sitzung text default null)
returns table(id bigint, wert text)
language plpgsql security definer set search_path = public as $$
declare n int; ok boolean := false;
begin
  if p_sitzung is not null and p_sitzung <> '' then
    perform kf_admin(p_sitzung); ok := true;
  else
    select count(*) into n from login_versuche
      where store_id = p_store and erfolg = false and grund = 'zugang_falsch' and ts > now() - interval '5 minutes';
    if n >= 8 then raise exception 'gesperrt' using errcode = '42501'; end if;
    if exists (select 1 from stores s where s.id = p_store and s.pin = p_pin) then ok := true;
    else
      insert into login_versuche (geraet_id, store_id, erfolg, grund, ip, user_agent, zaehlt)
        values (null, p_store, false, 'zugang_falsch', kf_ip(), kf_ua(), false);
      raise exception 'pin_falsch' using errcode = '42501';
    end if;
  end if;
  return query select i.id, i.wert from store_infos i where i.store_id = p_store and i.geheim;
end $$;

-- Organisation: anlegen / ändern / löschen
create or replace function public.store_info_speichern(p_sitzung text, p_id bigint, p_store text, p_bereich text,
  p_icon text, p_label text, p_wert text, p_hinweis text, p_geheim boolean, p_sort int)
returns bigint language plpgsql security definer set search_path = public as $$
declare r bigint;
begin
  perform kf_admin(p_sitzung);
  if p_id is null then
    insert into store_infos(store_id,bereich,icon,label,wert,hinweis,geheim,sort_order)
      values (p_store,p_bereich,p_icon,p_label,p_wert,p_hinweis,coalesce(p_geheim,false),coalesce(p_sort,0)) returning id into r;
  else
    update store_infos set bereich=p_bereich, icon=p_icon, label=p_label, wert=p_wert, hinweis=p_hinweis,
      geheim=coalesce(p_geheim,false), sort_order=coalesce(p_sort,0), aktualisiert_am=now() where id=p_id returning id into r;
  end if;
  return r;
end $$;

create or replace function public.store_info_loeschen(p_sitzung text, p_id bigint)
returns void language plpgsql security definer set search_path = public as $$
begin perform kf_admin(p_sitzung); delete from store_infos where id = p_id; end $$;

-- 21.12.26 (Nachtrag): Filialen dürfen ihre eigenen Einträge mit ihrem PIN ändern, Organisation per Sitzung alles.
-- Gleiche Bremse wie beim Lesen (8 Fehlversuche / 5 Min je Filiale). Die Funktionen store_info_speichern(p_sitzung, p_pin, p_id, p_store, ...)
-- und store_info_loeschen(p_sitzung, p_pin, p_id) ersetzen die ersten Versionen oben; Hilfsfunktion kf_store_schreibrecht ist nicht von außen aufrufbar.
