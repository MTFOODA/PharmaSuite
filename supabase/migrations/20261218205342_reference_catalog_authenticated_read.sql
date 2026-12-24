begin;
-- تسجيل الدخول لا يحجب المرجع العام؛ تظل كتابة بيانات الصيدلية محمية.
alter policy providers_public_open_data on greencare.catalog_providers to anon, authenticated;
alter policy products_public_open_reference on greencare.global_products to anon, authenticated;
commit;
