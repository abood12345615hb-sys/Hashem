-- patch 45: patch 44 revoked EXECUTE on internal_* helpers; internal_attachment_module is a pure
-- IMMUTABLE lookup (SECURITY INVOKER) evaluated inside storage.objects RLS policies
-- (attachments_insert/read/delete). Because RLS ORs all permissive policies on storage.objects,
-- it is evaluated for EVERY bucket (incl. product-images) and must be executable by authenticated.
-- internal_entity_module is already executable (used by document_attachments policies).
GRANT EXECUTE ON FUNCTION public.internal_attachment_module(text) TO authenticated;
