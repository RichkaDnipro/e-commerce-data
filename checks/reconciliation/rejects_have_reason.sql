SELECT reject_id, source_table
  FROM quarantine.rejects
 WHERE reason IS NULL OR reason = '' OR record IS NULL OR record = '{}'::jsonb;
