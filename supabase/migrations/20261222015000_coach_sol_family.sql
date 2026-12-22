-- The server owns the reviewed launch list. Storage validates the versioned
-- Sol family and tier, including historical data after an operator upgrade.
begin;
do $migration$
declare
  target regprocedure;
  definition text;
  old_guard text;
  new_guard text;
  sol_pattern constant text := $pattern$'^gpt-[1-9][0-9]{0,2}[.][0-9]{1,3}-sol$'$pattern$;
begin
  target := 'private.coach_response_is_valid_v4(jsonb,uuid,jsonb)'::regprocedure;
  definition := pg_get_functiondef(target);
  old_guard := $old$p_value #>> '{provenance,model_requested}' not in ('gpt-5.5', 'gpt-6.1-sol')$old$;
  new_guard := $new$(p_value #>> '{provenance,model_requested}' <> 'gpt-5.5'
          and p_value #>> '{provenance,model_requested}' !~ $new$ || sol_pattern || ')';
  if array_length(string_to_array(definition, old_guard), 1) <> 2 then
    raise exception 'Unexpected Sol response model guard';
  end if;
  definition := replace(definition, old_guard, new_guard);

  -- Match the tier check and the temporary v3 structural validation copy.
  old_guard := $old$p_value #>> '{provenance,model_requested}' = 'gpt-6.1-sol'$old$;
  if array_length(string_to_array(definition, old_guard), 1) <> 3 then
    raise exception 'Unexpected Sol tier or v3 compatibility guard';
  end if;
  new_guard := $new$p_value #>> '{provenance,model_requested}' ~ $new$ || sol_pattern;
  execute replace(definition, old_guard, new_guard);

  target := 'public.claim_coach_request_v8_local_date_legacy(uuid,text,uuid,text,date,text,text,text,text,timestamptz,timestamptz,integer,boolean)'::regprocedure;
  definition := pg_get_functiondef(target);
  old_guard := $old$p_model_requested not in ('gpt-5.5', 'gpt-6.1-sol')$old$;
  if array_length(string_to_array(definition, old_guard), 1) <> 2 then
    raise exception 'Unexpected Sol claim model guard';
  end if;
  new_guard := $new$(p_model_requested <> 'gpt-5.5' and p_model_requested !~ $new$ || sol_pattern || ')';
  execute replace(definition, old_guard, new_guard);
end;
$migration$;
commit;
