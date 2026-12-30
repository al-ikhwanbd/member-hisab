-- আল ইখওয়ান সদস্য লগইন: মোবাইল নম্বর থেকে বিদ্যমান Auth account খোঁজা
-- এই SQL শুধু MEMBER Supabase project-এর SQL Editor-এ একবার চালাবেন।
-- Main Hisab Supabase project-এ চালাবেন না।
-- পুরোনো অ্যাকাউন্টের internal Auth email/member-ID mapping অপরিবর্তিত থাকবে;
-- তাই পুরোনো সদস্যদের পাসওয়ার্ড নতুন করে সেট করতে হবে না।

create or replace function public.member_auth_email_for_mobile(p_mobile text)
returns text
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  matched_count integer;
  matched_email text;
  normalized_mobile text;
begin
  normalized_mobile := regexp_replace(coalesce(p_mobile, ''), '[^0-9]', '', 'g');

  if normalized_mobile !~ '^01[0-9]{9}$' then
    return null;
  end if;

  select count(*), min(u.email)
    into matched_count, matched_email
  from public.member_profiles p
  join auth.users u on u.id = p.id
  where regexp_replace(coalesce(p.mobile, ''), '[^0-9]', '', 'g') = normalized_mobile
    and p.status in ('pending', 'approved');

  -- একই মোবাইল নম্বরে একাধিক অ্যাকাউন্ট থাকলে ভুল অ্যাকাউন্টে লগইন ঠেকাতে
  -- কোনো email ফেরত দেওয়া হবে না।
  if matched_count <> 1 then
    return null;
  end if;

  return matched_email;
end;
$$;

revoke all on function public.member_auth_email_for_mobile(text) from public;
grant execute on function public.member_auth_email_for_mobile(text) to anon, authenticated;
