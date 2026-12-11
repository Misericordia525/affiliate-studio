-- Run in Supabase SQL Editor as project administrator.
create extension if not exists pg_cron;
create table if not exists public.studio_auto_days (
  day date primary key
);
alter table public.studio_auto_days enable row level security;
revoke all on public.studio_auto_days from public, anon, authenticated;
create or replace function public.studio_daily_drafts()
returns void language plpgsql security definer set search_path = '' as $$
declare
  d date := (now() at time zone 'Asia/Tokyo')::date;
  n integer := (d - date '2026-01-01');
  i integer;
  idx integer;
  tips text[] := array[
  '収納ケースは外寸だけでなく内寸も確認すると、入れたい物とのサイズ違いを防ぎやすくなります。',
  '引き出しの中は用途別に区切ると、必要な物を探しやすくなります。',
  '掃除道具を使う場所の近くに置くと、気づいた時に掃除を始めやすくなります。',
  '保存容器を選ぶ時は、冷蔵庫の棚の高さと奥行きも測っておきましょう。',
  '洗濯ネットは衣類の大きさと洗濯表示に合わせて選びましょう。',
  '詰め替え用品は容量あたりの価格も比較してみましょう。',
  '買い物前に日用品の在庫を確認すると、重複購入を減らしやすくなります。',
  'キッチン用品は洗いやすさや乾かしやすさも選ぶ基準に。',
  '玄関に鍵の定位置を作ると、出かける前に探す手間を減らせます。',
  '掃除用洗剤は対象素材と使用上の注意を確認してから使いましょう。',
  'タオルは使う場所ごとに収納すると、取り出しやすくなります。',
  'まとめ買いは収納場所と使い切れる量を確認してから。',
  '調理器具はよく使う順に配置すると、作業中に手を伸ばしやすくなります。',
  '物干し用品は使用時だけでなく収納時のサイズも確認しましょう。',
  '冷蔵庫の手前に期限の近い食品を置くと、使い忘れを防ぎやすくなります。',
  'ゴミ袋はゴミ箱の容量と開口部のサイズを確認して選びましょう。',
  '収納用品を買う前に、不要な物がないか見直してみましょう。',
  '掃除クロスは用途ごとに分けて管理すると使い分けやすくなります。'];
  intros text[] := array['今日の暮らしの工夫。','日用品選びの小さなポイント。','家事を見直すヒント。','買う前に確認したいこと。','暮らしを整えるアイデア。','毎日のちょっとした工夫。','生活用品のチェックポイント。'];
  slots text[] := array['08:00','12:00','20:00'];
  owner_id uuid := '81afbf34-f9ab-4a22-a7ad-b35b981611f5';
  body text;
begin
  insert into public.studio_auto_days(day) values(d) on conflict do nothing;
  if not found then return; end if;
  for i in 1..3 loop
    idx := mod(mod(n*3+i-1,18)+18,18)+1;
    body := intros[mod(mod(n/6+i-1,7)+7,7)+1] || E'\n' || tips[idx] || E'\n#暮らしの工夫 #日用品';
    insert into public.studio_items(owner,kind,payload)
    values(owner_id,'post',jsonb_build_object('text',body,'done',false,'schedule',d::text||'T'||slots[i],'auto_day',d::text));
  end loop;
end; $$;
revoke all on function public.studio_daily_drafts() from public, anon, authenticated;
-- 22:00 UTC = 07:00 JST next day. Explicit UTC schedule via cron default timezone.
select cron.schedule('affiliate-studio-daily', '0 22 * * *', 'select public.studio_daily_drafts();');
-- Generate today's three drafts as an initial test. Re-running is safe.
select public.studio_daily_drafts();
