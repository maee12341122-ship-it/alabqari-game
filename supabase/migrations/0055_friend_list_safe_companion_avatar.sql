-- AL ABQARI 0055: expose only a connected player's selected friend avatar.
-- This is scoped to the caller's accepted/pending relationships and does not
-- broaden direct SELECT access to player_profiles or player_settings.

begin;

CREATE OR REPLACE FUNCTION public.alabqari_friend_list(p_player_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare v_code text;
begin
  perform public.alabqari_assert_owned_player(p_player_id);
  perform public.alabqari_assert_social_allowed(p_player_id);
  select friend_code into v_code
    from public.player_friend_codes
    where player_id=p_player_id;

  return jsonb_build_object(
    'ok',true,
    'friendCode',v_code,
    'friends',coalesce((
      select jsonb_agg(jsonb_build_object(
        'friendshipId',f.id,
        'playerId',p.id,
        'displayName',p.display_name,
        'avatarKey',coalesce(
          nullif(ps.active_cosmetics->>'avatar',''),
          nullif(ps.active_cosmetic_key,''),
          p.avatar_key
        ),
        'friendCode',c.friend_code
      ) order by p.display_name)
      from public.player_friendships f
      join public.player_profiles p
        on p.id=case when f.player_low=p_player_id then f.player_high else f.player_low end
      left join public.player_settings ps on ps.player_id=p.id
      left join public.player_friend_codes c on c.player_id=p.id
      where p_player_id in (f.player_low,f.player_high)
        and f.status='accepted'
        and p.is_active=true
    ),'[]'::jsonb),
    'incoming',coalesce((
      select jsonb_agg(jsonb_build_object(
        'friendshipId',f.id,
        'playerId',p.id,
        'displayName',p.display_name,
        'avatarKey',coalesce(
          nullif(ps.active_cosmetics->>'avatar',''),
          nullif(ps.active_cosmetic_key,''),
          p.avatar_key
        )
      ) order by f.created_at desc)
      from public.player_friendships f
      join public.player_profiles p on p.id=f.requested_by
      left join public.player_settings ps on ps.player_id=p.id
      where p_player_id in (f.player_low,f.player_high)
        and f.status='pending'
        and f.requested_by<>p_player_id
    ),'[]'::jsonb),
    'outgoing',coalesce((
      select jsonb_agg(jsonb_build_object(
        'friendshipId',f.id,
        'playerId',p.id,
        'displayName',p.display_name,
        'avatarKey',coalesce(
          nullif(ps.active_cosmetics->>'avatar',''),
          nullif(ps.active_cosmetic_key,''),
          p.avatar_key
        )
      ) order by f.created_at desc)
      from public.player_friendships f
      join public.player_profiles p
        on p.id=case when f.player_low=p_player_id then f.player_high else f.player_low end
      left join public.player_settings ps on ps.player_id=p.id
      where p_player_id in (f.player_low,f.player_high)
        and f.status='pending'
        and f.requested_by=p_player_id
    ),'[]'::jsonb)
  );
end;
$function$;

commit;
