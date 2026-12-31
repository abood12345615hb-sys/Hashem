--
-- PostgreSQL database dump
--


-- Dumped from database version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)
-- Dumped by pg_dump version 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Data for Name: currencies; Type: TABLE DATA; Schema: public; Owner: -
--

SET SESSION AUTHORIZATION DEFAULT;


COPY public.currencies (code, name, symbol, decimals, is_base, is_active, created_at, updated_at) FROM stdin;
OMR	ريال عماني	ر.ع.	3	t	t	2026-12-20 23:20:59.180548+03	2026-12-30 07:49:34.008438+03
SAR	ريال سعودي	ر.س	2	f	t	2026-12-20 23:20:59.180548+03	2026-12-30 07:49:34.008438+03
USD	دولار أمريكي	$	2	f	t	2026-12-20 23:20:59.180548+03	2026-12-30 07:49:34.008438+03
\.



--
-- Data for Name: accounts; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.accounts (id, code, name, account_type, parent_id, is_group, is_system, is_active, note, created_at, updated_at, created_by, currency_code) FROM stdin;
f5c8675f-7f82-4082-9ffe-069ec28942ed	1	الأصول	asset	\N	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
99948b40-c2ea-4844-a056-2685d38b48e3	11	الأصول المتداولة	asset	f5c8675f-7f82-4082-9ffe-069ec28942ed	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
22f84d7c-3417-4553-965f-f56740a71345	1101	النقدية بالصناديق	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
e67bf7b1-78bd-4810-b996-63e49f335f25	1102	الحسابات البنكية	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
3637410f-0bf7-4f26-948e-6eb6476961bb	1103	المحافظ والتحويلات الإلكترونية	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
1577265b-82f6-42de-81e5-f36c0dad2a52	1110	العملاء (ذمم مدينة)	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
8eba4da4-854f-4b67-8651-105f0f2dfae8	1120	المخزون	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
6b2dfa12-7573-4fe4-af9c-bdac7d27fbbe	1130	بضاعة في الطريق	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
491b5ea7-7055-4bff-b22a-452551429c0d	1140	ضريبة القيمة المضافة - مدخلات	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
d29dc2ad-b339-4910-b931-687931a7959d	1150	سلف الموظفين	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
9330b219-db55-4a28-9e5e-7a329a93bf22	1160	حسابات ما بين الفروع	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
e3f86df5-adf3-4d53-b441-ac4532b5bfa1	12	الأصول الثابتة	asset	f5c8675f-7f82-4082-9ffe-069ec28942ed	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
80bdfd87-b3db-4ff0-a7dd-136242ab420e	1201	الأثاث والتجهيزات	asset	e3f86df5-adf3-4d53-b441-ac4532b5bfa1	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
aea30569-d3a1-4239-bc1a-ac5ac4fb8312	1202	المعدات والأجهزة	asset	e3f86df5-adf3-4d53-b441-ac4532b5bfa1	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
5f839939-ac83-45bc-80ba-93d07c9b5da1	1203	مجمع الإهلاك	asset	e3f86df5-adf3-4d53-b441-ac4532b5bfa1	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
e62d6eaf-bd1b-4a2b-8d48-888cded64b0c	2	الخصوم	liability	\N	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
cea9e792-e213-4a37-bec6-456aedd156ae	21	الخصوم المتداولة	liability	e62d6eaf-bd1b-4a2b-8d48-888cded64b0c	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
16b012c0-c0f7-4712-8ca5-565dd3a4e1d9	2101	الموردون (ذمم دائنة)	liability	cea9e792-e213-4a37-bec6-456aedd156ae	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
9131e5d4-1584-449c-9416-d7bc08180871	2102	رواتب وأجور مستحقة	liability	cea9e792-e213-4a37-bec6-456aedd156ae	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
49a01578-4a4e-4083-a96a-d1fb75790adb	2103	ضريبة القيمة المضافة - مخرجات	liability	cea9e792-e213-4a37-bec6-456aedd156ae	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
e9bf9337-da8b-43fb-89c3-f8ccb52ba12e	2104	مصروفات مستحقة	liability	cea9e792-e213-4a37-bec6-456aedd156ae	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
f7f6a93c-6c03-4e31-ad18-d3335ec44535	22	الخصوم طويلة الأجل	liability	e62d6eaf-bd1b-4a2b-8d48-888cded64b0c	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
f1500dc0-b21a-4259-b792-94e35d6b72be	2201	قروض طويلة الأجل	liability	f7f6a93c-6c03-4e31-ad18-d3335ec44535	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
c4e624d2-3c04-4eb9-a82a-38cadef9b68f	3	حقوق الملكية	equity	\N	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
733101d7-fc9c-401c-be40-21bc7f34f043	3101	رأس المال	equity	c4e624d2-3c04-4eb9-a82a-38cadef9b68f	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
69577865-de08-4de8-99ad-a58b7086848d	3102	جاري الشركاء	equity	c4e624d2-3c04-4eb9-a82a-38cadef9b68f	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
55f7afbb-bf23-4bb6-935f-a6ff5009c7eb	3103	الأرباح المبقاة	equity	c4e624d2-3c04-4eb9-a82a-38cadef9b68f	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
880a7f17-c929-4fd4-9812-c0b072b17824	3104	أرصدة افتتاحية	equity	c4e624d2-3c04-4eb9-a82a-38cadef9b68f	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
0b5cb6ab-a550-4e87-875e-beb9ee51b225	4	الإيرادات	revenue	\N	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
7bf32c2b-2d6a-4be7-97c7-37c4f97c1523	41	إيرادات المبيعات	revenue	0b5cb6ab-a550-4e87-875e-beb9ee51b225	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
3626b41b-646f-4c4b-ab73-021f51664fac	4101	المبيعات	revenue	7bf32c2b-2d6a-4be7-97c7-37c4f97c1523	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
118107a3-2c4e-4ecf-ba32-dfa369cb4dc9	4102	مردودات المبيعات	revenue	7bf32c2b-2d6a-4be7-97c7-37c4f97c1523	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
67c2ce42-d83a-49fa-9521-e1a2966015a2	4103	خصومات المبيعات	revenue	7bf32c2b-2d6a-4be7-97c7-37c4f97c1523	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
3bfc4386-b825-4576-893f-c0b214e8bc9e	42	إيرادات أخرى	revenue	0b5cb6ab-a550-4e87-875e-beb9ee51b225	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
98f87fcc-7c5e-46b0-b5df-41a2d3f1b742	4201	إيرادات أخرى	revenue	3bfc4386-b825-4576-893f-c0b214e8bc9e	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
9dd1fd05-f6ba-4222-adca-78068fdf7541	5	تكلفة المبيعات	expense	\N	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
3f927de2-bcf1-4a9f-bb0d-63d9bda8b890	5101	تكلفة البضاعة المباعة	expense	9dd1fd05-f6ba-4222-adca-78068fdf7541	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
908466dc-eeb2-4310-8bdc-c781c2960a82	5102	فروقات الجرد	expense	9dd1fd05-f6ba-4222-adca-78068fdf7541	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
59062946-9b76-4543-9784-9786d9fe6feb	5103	تالف وهالك	expense	9dd1fd05-f6ba-4222-adca-78068fdf7541	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
1e04d7d7-17b5-4470-99ee-4fde36f9ff98	5104	فروقات استلام التحويلات	expense	9dd1fd05-f6ba-4222-adca-78068fdf7541	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
6bc14a1d-e06e-466d-adc5-be14a6c69c05	6	المصروفات التشغيلية	expense	\N	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
57827716-28c2-469a-8420-066f972a229f	61	الرواتب والأجور	expense	6bc14a1d-e06e-466d-adc5-be14a6c69c05	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
3fd3fac7-eec7-4ceb-be02-a6ce262b1394	6101	الرواتب الأساسية	expense	57827716-28c2-469a-8420-066f972a229f	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
7410e49f-7da2-42f6-b1df-7bdc50e6d419	6102	المكافآت والحوافز	expense	57827716-28c2-469a-8420-066f972a229f	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
ec500303-a688-4257-8d0e-6a411f0894aa	6103	خصومات وجزاءات الموظفين	expense	57827716-28c2-469a-8420-066f972a229f	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
329c9310-4d8b-45b3-af6f-a46a038eaa2f	6104	عمولات المبيعات	expense	57827716-28c2-469a-8420-066f972a229f	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
e9490104-3fe5-4b87-9cd7-2801cd000fd4	62	مصروفات التشغيل	expense	6bc14a1d-e06e-466d-adc5-be14a6c69c05	t	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
3559fb18-7a30-4a9a-b490-975118119b7b	6201	إيجارات	expense	e9490104-3fe5-4b87-9cd7-2801cd000fd4	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
7c05c7e3-7f31-47dd-adf5-383590cd96d1	6202	كهرباء	expense	e9490104-3fe5-4b87-9cd7-2801cd000fd4	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
e7b5841f-99c3-40ba-8092-e6ba1058de88	6203	مياه	expense	e9490104-3fe5-4b87-9cd7-2801cd000fd4	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
beda0221-7c6e-428b-afdb-278d56b2001f	6204	إنترنت واتصالات	expense	e9490104-3fe5-4b87-9cd7-2801cd000fd4	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
5d3da0f8-fd56-450d-bdb3-30c3fdc45225	6290	عجز وزيادة الصندوق	expense	e9490104-3fe5-4b87-9cd7-2801cd000fd4	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
2c6cc167-9ed4-42c1-ab21-f6bf8b357145	6299	مصروفات أخرى	expense	e9490104-3fe5-4b87-9cd7-2801cd000fd4	f	t	t	\N	2026-12-20 23:20:58.60755+03	2026-12-20 23:20:58.60755+03	\N	\N
dd980a8b-cba9-474b-9f0e-b23f6b6c07c5	1104	شيكات تحت التحصيل	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
63c6bf6f-d688-491a-ab27-62e4d4321be7	1170	مصروفات مدفوعة مقدماً	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
fe4c4b9c-aa5d-4221-bfac-631f4e60b6a0	1204	المباني	asset	e3f86df5-adf3-4d53-b441-ac4532b5bfa1	f	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
207495ff-ded4-4488-baf7-3bc173d33c0f	1205	السيارات ووسائل النقل	asset	e3f86df5-adf3-4d53-b441-ac4532b5bfa1	f	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
40e8c2dc-223d-47ed-b636-2f630647cfca	1206	أجهزة الحاسب والبرمجيات	asset	e3f86df5-adf3-4d53-b441-ac4532b5bfa1	f	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
ef84457b-1be1-4242-b4ab-eaedc7fbd4f4	2105	شيكات مستحقة الدفع	liability	cea9e792-e213-4a37-bec6-456aedd156ae	f	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
7dc6f3e2-0946-4e5c-bc4c-f159846611e1	2106	إيرادات مقبوضة مقدماً	liability	cea9e792-e213-4a37-bec6-456aedd156ae	f	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
02eccb4c-ad51-4255-80bc-166defe5cf19	4202	أرباح بيع أصول ثابتة	revenue	3bfc4386-b825-4576-893f-c0b214e8bc9e	f	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
2542afbe-a357-4800-abbe-d4cb2f048e62	63	مصروفات أخرى وإهلاكات	expense	6bc14a1d-e06e-466d-adc5-be14a6c69c05	t	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
53ae5f9e-7bcc-4200-8131-076cd109c6fd	6301	مصروف الإهلاك	expense	2542afbe-a357-4800-abbe-d4cb2f048e62	f	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
8fa06223-43c3-401a-8d8a-d73c4c084c21	6302	خسائر بيع واستبعاد أصول	expense	2542afbe-a357-4800-abbe-d4cb2f048e62	f	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
2f54f1fd-40c5-482e-b1e2-eca8ae90aaf7	6303	مصروفات وعمولات بنكية	expense	2542afbe-a357-4800-abbe-d4cb2f048e62	f	t	t	\N	2026-12-20 23:20:58.697073+03	2026-12-20 23:20:58.697073+03	\N	\N
3895cc31-d632-4486-93b2-bbe193003b91	1111	مخصص الديون المشكوك في تحصيلها	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:59.219377+03	2026-12-20 23:20:59.219377+03	\N	\N
57a43356-3439-4523-8188-e3dde0e2b809	1151	عُهد الموظفين	asset	99948b40-c2ea-4844-a056-2685d38b48e3	f	t	t	\N	2026-12-20 23:20:59.219377+03	2026-12-20 23:20:59.219377+03	\N	\N
4fda520b-5a1e-49c9-9aa2-4628cde94e87	2107	قروض قصيرة الأجل	liability	cea9e792-e213-4a37-bec6-456aedd156ae	f	t	t	\N	2026-12-20 23:20:59.219377+03	2026-12-20 23:20:59.219377+03	\N	\N
9436beb3-a57b-4994-8f18-ca0369a77c57	2108	زكاة مستحقة	liability	cea9e792-e213-4a37-bec6-456aedd156ae	f	t	t	\N	2026-12-20 23:20:59.219377+03	2026-12-20 23:20:59.219377+03	\N	\N
c8644345-af5a-4693-aed3-2aa647bdded1	2109	ضريبة القيمة المضافة المستحقة	liability	cea9e792-e213-4a37-bec6-456aedd156ae	f	t	t	\N	2026-12-20 23:20:59.219377+03	2026-12-20 23:20:59.219377+03	\N	\N
4e0b04d2-a203-4520-a190-1673f2479bb7	4203	أرباح فروق العملة	revenue	3bfc4386-b825-4576-893f-c0b214e8bc9e	f	t	t	\N	2026-12-20 23:20:59.219377+03	2026-12-20 23:20:59.219377+03	\N	\N
1112408c-852c-417f-85bd-b1867af48e31	4204	خصم مكتسب من الموردين	revenue	3bfc4386-b825-4576-893f-c0b214e8bc9e	f	t	t	\N	2026-12-20 23:20:59.219377+03	2026-12-20 23:20:59.219377+03	\N	\N
536d70f2-6a66-49a5-b24e-93bbc63652db	6304	مصروف الديون المعدومة والمشكوك فيها	expense	2542afbe-a357-4800-abbe-d4cb2f048e62	f	t	t	\N	2026-12-20 23:20:59.219377+03	2026-12-20 23:20:59.219377+03	\N	\N
e1a932a0-61a0-4e85-94dc-e10e713aae71	6305	فوائد ومصروفات تمويلية	expense	2542afbe-a357-4800-abbe-d4cb2f048e62	f	t	t	\N	2026-12-20 23:20:59.219377+03	2026-12-20 23:20:59.219377+03	\N	\N
0f83d025-0d24-4faf-bd02-ad8a9994e409	6306	مصروف الزكاة	expense	2542afbe-a357-4800-abbe-d4cb2f048e62	f	t	t	\N	2026-12-20 23:20:59.219377+03	2026-12-20 23:20:59.219377+03	\N	\N
672cfff3-2fce-41dd-ab51-a5bc0f3d3dde	6307	خسائر فروق العملة	expense	2542afbe-a357-4800-abbe-d4cb2f048e62	f	t	t	\N	2026-12-20 23:20:59.219377+03	2026-12-20 23:20:59.219377+03	\N	\N
ee40bbd2-ca34-415f-b40f-83bdd2fe8ce6	5107	هدايا ترويجية	expense	9dd1fd05-f6ba-4222-adca-78068fdf7541	f	t	t	\N	2026-12-20 23:21:00.379618+03	2026-12-20 23:21:00.379618+03	\N	\N
8b5bc912-8532-462e-b83b-651cca4e5caa	5105	تستر وعينات تجريبية	expense	9dd1fd05-f6ba-4222-adca-78068fdf7541	f	t	t	\N	2026-12-20 23:21:00.379618+03	2026-12-20 23:21:00.379618+03	\N	\N
a1fef98b-459d-4038-bb60-086835191e7e	5106	مسروقات وفقد بضاعة	expense	9dd1fd05-f6ba-4222-adca-78068fdf7541	f	t	t	\N	2026-12-20 23:21:00.379618+03	2026-12-20 23:21:00.379618+03	\N	\N
\.



--
-- Data for Name: account_mappings; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.account_mappings (key, label, account_id, updated_at) FROM stdin;
cash_default	الصندوق الافتراضي (عند غياب طريقة الدفع)	22f84d7c-3417-4553-965f-f56740a71345	2026-12-20 23:20:58.613116+03
receivables	العملاء (ذمم مدينة)	1577265b-82f6-42de-81e5-f36c0dad2a52	2026-12-20 23:20:58.613116+03
inventory	المخزون	8eba4da4-854f-4b67-8651-105f0f2dfae8	2026-12-20 23:20:58.613116+03
inventory_transit	بضاعة في الطريق	6b2dfa12-7573-4fe4-af9c-bdac7d27fbbe	2026-12-20 23:20:58.613116+03
vat_input	ضريبة المشتريات (مدخلات)	491b5ea7-7055-4bff-b22a-452551429c0d	2026-12-20 23:20:58.613116+03
employee_advances	سلف الموظفين	d29dc2ad-b339-4910-b931-687931a7959d	2026-12-20 23:20:58.613116+03
inter_branch	حسابات ما بين الفروع	9330b219-db55-4a28-9e5e-7a329a93bf22	2026-12-20 23:20:58.613116+03
payables	الموردون (ذمم دائنة)	16b012c0-c0f7-4712-8ca5-565dd3a4e1d9	2026-12-20 23:20:58.613116+03
payroll_payable	رواتب وأجور مستحقة	9131e5d4-1584-449c-9416-d7bc08180871	2026-12-20 23:20:58.613116+03
vat_output	ضريبة المبيعات (مخرجات)	49a01578-4a4e-4083-a96a-d1fb75790adb	2026-12-20 23:20:58.613116+03
opening_equity	أرصدة افتتاحية	880a7f17-c929-4fd4-9812-c0b072b17824	2026-12-20 23:20:58.613116+03
sales_revenue	المبيعات	3626b41b-646f-4c4b-ab73-021f51664fac	2026-12-20 23:20:58.613116+03
sales_returns	مردودات المبيعات	118107a3-2c4e-4ecf-ba32-dfa369cb4dc9	2026-12-20 23:20:58.613116+03
sales_discount	خصومات المبيعات	67c2ce42-d83a-49fa-9521-e1a2966015a2	2026-12-20 23:20:58.613116+03
other_income_default	إيرادات أخرى (افتراضي)	98f87fcc-7c5e-46b0-b5df-41a2d3f1b742	2026-12-20 23:20:58.613116+03
cogs	تكلفة البضاعة المباعة	3f927de2-bcf1-4a9f-bb0d-63d9bda8b890	2026-12-20 23:20:58.613116+03
stock_count_diff	فروقات الجرد	908466dc-eeb2-4310-8bdc-c781c2960a82	2026-12-20 23:20:58.613116+03
damaged_loss	تالف وهالك	59062946-9b76-4543-9784-9786d9fe6feb	2026-12-20 23:20:58.613116+03
transfer_loss	فروقات استلام التحويلات	1e04d7d7-17b5-4470-99ee-4fde36f9ff98	2026-12-20 23:20:58.613116+03
payroll_base	الرواتب الأساسية	3fd3fac7-eec7-4ceb-be02-a6ce262b1394	2026-12-20 23:20:58.613116+03
payroll_bonus	المكافآت والحوافز	7410e49f-7da2-42f6-b1df-7bdc50e6d419	2026-12-20 23:20:58.613116+03
payroll_deduction	خصومات وجزاءات الموظفين	ec500303-a688-4257-8d0e-6a411f0894aa	2026-12-20 23:20:58.613116+03
payroll_commission	عمولات المبيعات	329c9310-4d8b-45b3-af6f-a46a038eaa2f	2026-12-20 23:20:58.613116+03
cash_difference	عجز وزيادة الصندوق	5d3da0f8-fd56-450d-bdb3-30c3fdc45225	2026-12-20 23:20:58.613116+03
expense_default	مصروفات أخرى (افتراضي)	2c6cc167-9ed4-42c1-ab21-f6bf8b357145	2026-12-20 23:20:58.613116+03
fixed_assets_default	الأصول الثابتة (افتراضي)	aea30569-d3a1-4239-bc1a-ac5ac4fb8312	2026-12-20 23:20:58.702252+03
accumulated_depreciation	مجمع الإهلاك	5f839939-ac83-45bc-80ba-93d07c9b5da1	2026-12-20 23:20:58.702252+03
retained_earnings	الأرباح المبقاة (قيد الإقفال)	55f7afbb-bf23-4bb6-935f-a6ff5009c7eb	2026-12-20 23:20:58.702252+03
stock_adjustment	تسويات المخزون اليدوية	908466dc-eeb2-4310-8bdc-c781c2960a82	2026-12-20 23:20:58.702252+03
cheques_receivable	شيكات تحت التحصيل	dd980a8b-cba9-474b-9f0e-b23f6b6c07c5	2026-12-20 23:20:58.702252+03
cheques_payable	شيكات مستحقة الدفع	ef84457b-1be1-4242-b4ab-eaedc7fbd4f4	2026-12-20 23:20:58.702252+03
asset_disposal_gain	أرباح بيع أصول ثابتة	02eccb4c-ad51-4255-80bc-166defe5cf19	2026-12-20 23:20:58.702252+03
depreciation_expense	مصروف الإهلاك	53ae5f9e-7bcc-4200-8131-076cd109c6fd	2026-12-20 23:20:58.702252+03
asset_disposal_loss	خسائر بيع واستبعاد أصول	8fa06223-43c3-401a-8d8a-d73c4c084c21	2026-12-20 23:20:58.702252+03
loans_payable	القروض (افتراضي)	f1500dc0-b21a-4259-b792-94e35d6b72be	2026-12-20 23:20:59.223005+03
prepaid_expenses	مصروفات مدفوعة مقدماً	63c6bf6f-d688-491a-ab27-62e4d4321be7	2026-12-20 23:20:59.223005+03
deferred_revenue	إيرادات مقبوضة مقدماً	7dc6f3e2-0946-4e5c-bc4c-f159846611e1	2026-12-20 23:20:59.223005+03
bank_charges	مصروفات وعمولات بنكية	2f54f1fd-40c5-482e-b1e2-eca8ae90aaf7	2026-12-20 23:20:59.223005+03
bad_debt_provision	مخصص الديون المشكوك فيها	3895cc31-d632-4486-93b2-bbe193003b91	2026-12-20 23:20:59.223005+03
employee_custody	عُهد الموظفين	57a43356-3439-4523-8188-e3dde0e2b809	2026-12-20 23:20:59.223005+03
zakat_payable	زكاة مستحقة	9436beb3-a57b-4994-8f18-ca0369a77c57	2026-12-20 23:20:59.223005+03
vat_payable	ضريبة القيمة المضافة المستحقة	c8644345-af5a-4693-aed3-2aa647bdded1	2026-12-20 23:20:59.223005+03
fx_gain	أرباح فروق العملة	4e0b04d2-a203-4520-a190-1673f2479bb7	2026-12-20 23:20:59.223005+03
purchase_discount	خصم مكتسب (إشعارات الموردين)	1112408c-852c-417f-85bd-b1867af48e31	2026-12-20 23:20:59.223005+03
bad_debt_expense	مصروف الديون المعدومة	536d70f2-6a66-49a5-b24e-93bbc63652db	2026-12-20 23:20:59.223005+03
loan_interest	فوائد ومصروفات تمويلية	e1a932a0-61a0-4e85-94dc-e10e713aae71	2026-12-20 23:20:59.223005+03
zakat_expense	مصروف الزكاة	0f83d025-0d24-4faf-bd02-ad8a9994e409	2026-12-20 23:20:59.223005+03
fx_loss	خسائر فروق العملة	672cfff3-2fce-41dd-ab51-a5bc0f3d3dde	2026-12-20 23:20:59.223005+03
gifts_expense	هدايا ترويجية	ee40bbd2-ca34-415f-b40f-83bdd2fe8ce6	2026-12-20 23:21:00.383834+03
tester_expense	تستر وعينات تجريبية	8b5bc912-8532-462e-b83b-651cca4e5caa	2026-12-20 23:21:00.383834+03
theft_loss	مسروقات وفقد بضاعة	a1fef98b-459d-4038-bb60-086835191e7e	2026-12-20 23:21:00.383834+03
\.



--
-- Data for Name: app_release; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.app_release (id, version, published_at, request_id, checked_at) FROM stdin;
t	\N	\N	\N	\N
\.



--
-- Data for Name: branches; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.branches (id, code, name, type, manager_id, phone, address, is_active, created_at, updated_at, created_by, is_kiosk, parent_branch_id, location_note, is_online) FROM stdin;
9c054111-55aa-4e37-b192-131ba7040a74	MAIN	المخزن الرئيسي	main_warehouse	\N	\N	\N	t	2027-01-01 01:27:16.12801+03	2027-01-01 01:27:16.12801+03	\N	f	\N	\N	f
\.



--
-- Data for Name: company_profile; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.company_profile (id, name, logo_url, tax_number, phone, address, invoice_footer, created_at, updated_at, created_by, name_en, commercial_register, po_box, postal_code, mobile, qr_store_url, qr_social_url, return_policy_text, receipt_format, social_handle) FROM stdin;
910692c4-c4ac-4972-a7ba-4e382f39435c	هاشم للطيب والعطور	\N	\N	\N	\N	شكراً لتسوقكم معنا	2026-12-20 23:20:58.261874+03	2026-12-20 23:20:58.261874+03	\N	\N	\N	\N	\N	\N	\N	\N	\N	thermal_80	\N
\.



--
-- Data for Name: expense_categories; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.expense_categories (id, name, kind, is_active, created_at, updated_at, created_by, account_id) FROM stdin;
a457de33-c556-4428-a20a-d0521dd94145	رواتب	salary	t	2026-12-20 23:20:58.264367+03	2026-12-20 23:20:58.617966+03	\N	3fd3fac7-eec7-4ceb-be02-a6ce262b1394
30ca4165-6922-4284-9361-b0407617a2a2	إيجارات	rent	t	2026-12-20 23:20:58.264367+03	2026-12-20 23:20:58.617966+03	\N	3559fb18-7a30-4a9a-b490-975118119b7b
368dea85-016c-4029-969a-125b0276a915	كهرباء	electricity	t	2026-12-20 23:20:58.264367+03	2026-12-20 23:20:58.617966+03	\N	7c05c7e3-7f31-47dd-adf5-383590cd96d1
fc4d1963-e3b4-48af-8199-eb79bc7c3cc8	ماء	water	t	2026-12-20 23:20:58.264367+03	2026-12-20 23:20:58.617966+03	\N	e7b5841f-99c3-40ba-8092-e6ba1058de88
e1db2976-f8a3-487d-a648-30f5424215a3	إنترنت	internet	t	2026-12-20 23:20:58.264367+03	2026-12-20 23:20:58.617966+03	\N	beda0221-7c6e-428b-afdb-278d56b2001f
ad36db5d-1774-4db2-8140-4e16929f786c	عمولات الموظفين	commission	t	2026-12-20 23:20:58.264367+03	2026-12-20 23:20:58.617966+03	\N	329c9310-4d8b-45b3-af6f-a46a038eaa2f
84be7082-b822-4c2a-948a-17058d0eda6f	مصروفات تشغيلية أخرى	other	t	2026-12-20 23:20:58.264367+03	2026-12-20 23:20:58.617966+03	\N	2c6cc167-9ed4-42c1-ab21-f6bf8b357145
\.



--
-- Data for Name: income_types; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.income_types (id, name, is_active, created_at, updated_at, created_by, account_id) FROM stdin;
b57e4aca-5337-4e61-aaa1-980fcf9122ae	إيرادات أخرى	t	2026-12-20 23:20:58.264762+03	2026-12-20 23:20:58.618739+03	\N	98f87fcc-7c5e-46b0-b5df-41a2d3f1b742
\.



--
-- Data for Name: leave_types; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.leave_types (id, name, is_paid, annual_days, is_active, created_at, updated_at, created_by) FROM stdin;
5d317981-73db-4c06-81ce-e2a62c3abded	إجازة سنوية	t	30.00	t	2026-12-20 23:20:59.305297+03	2026-12-20 23:20:59.305297+03	\N
61c0c03c-7568-4aea-8534-f6cac7a57445	إجازة مرضية	t	14.00	t	2026-12-20 23:20:59.305297+03	2026-12-20 23:20:59.305297+03	\N
2600ca29-1141-4e90-bda4-b8a9ee14aade	إجازة طارئة	t	5.00	t	2026-12-20 23:20:59.305297+03	2026-12-20 23:20:59.305297+03	\N
642d9374-006f-4f0b-9ff1-9ffa7602107b	إجازة بدون راتب	f	0.00	t	2026-12-20 23:20:59.305297+03	2026-12-20 23:20:59.305297+03	\N
\.



--
-- Data for Name: payment_methods; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.payment_methods (id, name, type, account_info, is_cash, is_active, created_at, updated_at, created_by, account_id, currency_code) FROM stdin;
9ce1a0ac-29df-4572-a7a4-23547c025865	نقدي	cash	\N	t	t	2026-12-20 23:20:58.263408+03	2026-12-20 23:20:58.617255+03	\N	22f84d7c-3417-4553-965f-f56740a71345	\N
f3d5150d-b447-4830-a445-f372c2aec758	تحويل	transfer	\N	f	t	2026-12-20 23:20:58.263408+03	2026-12-20 23:20:58.617255+03	\N	e67bf7b1-78bd-4810-b996-63e49f335f25	\N
0d7cc83c-6228-4df5-9271-1129e3add19b	شبكة	bank	\N	f	t	2026-12-20 23:20:58.263408+03	2026-12-20 23:21:00.705607+03	\N	e67bf7b1-78bd-4810-b996-63e49f335f25	\N
\.



--
-- Data for Name: permissions; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.permissions (id, module, action) FROM stdin;
eb25dc25-4c42-471c-808e-958cfb950207	dashboard	view
ed9a90cc-4275-42cd-ad58-7c2da467e8b7	products	view
bf22c8e6-eebc-40df-a126-e162f779dcc6	categories	view
6d903392-5c17-4938-90f0-dd09c26dce56	inventory	view
2c796032-a738-4d13-a77b-ba869aa7a506	requests	view
18289685-62c3-499e-9b34-b299a1157390	transfers	view
ce5bc54f-dcde-4196-a524-b22ed68a46e9	stock_counts	view
06c4ab52-bbf4-42d3-b16f-c9078621d29b	damaged	view
1848d29e-76d9-40ca-90dc-b501361de726	suppliers	view
ed25f349-b288-4f80-b331-88f5d085b8da	purchases	view
f8e70d4d-dac2-4b99-a092-d84bbf47799b	pos	view
cdbf6b4c-fc01-47b3-8837-41ce5ba063e7	sales	view
d9985ab2-10c4-4342-a159-ef7ec07c0cc9	customers	view
1384a771-b61a-4602-b296-193dd124c13d	returns	view
773f52bf-251f-4f3d-99b7-1eb5a7b93936	exchanges	view
6f28915a-24ff-4df6-a45c-688d7bed2f8e	shifts	view
f126ba99-3bb5-4929-9b2d-0e982a105297	expenses	view
04bac37d-e47b-4795-ad5a-ec975f87cbd2	income	view
e3a17f96-3484-4fda-b3a0-e816b78c7dc4	cashbox	view
7a27dc03-2755-4c81-a208-2a8077f00ad3	branch_accounts	view
3274da6b-16c0-455b-9233-40b3a116d8aa	taxes	view
faaad6a5-d26f-432b-8605-a9092d8c3252	profit_loss	view
2caeefa7-a619-4a93-ab32-cf17fb8bf960	employees	view
f87bfe06-5b40-4b2e-b1de-1a69a7ec54e1	payroll	view
0248f756-71a3-49ed-9f5c-a437d8a72231	commissions	view
09c0bd8c-da86-4980-84c4-831f5faae479	reports	view
6969e4ae-dc18-4af0-a950-3c66fd99587c	branches	view
49469297-7f78-41f0-8ce6-9cfdaded89c7	users	view
7482ce79-4862-426e-b055-022b57f66a50	roles	view
def53c04-2db6-434e-811f-fca7374cfd28	audit	view
851ebf56-72bb-4404-9d19-b7dc3be43143	settings	view
389a6878-c110-4542-a971-c8d57bc60206	dashboard	create
a5d0233c-68b1-4440-b898-258e4f8d1dc0	products	create
191d0f59-5775-4bfa-a439-6c3427695256	categories	create
52568c2a-3619-4d4e-96f3-d1ab29ddc099	inventory	create
b596a43e-1260-4575-b6e0-13362ab70321	requests	create
ac2a0b3f-606b-4866-be8e-02a2e6577003	transfers	create
b0790ed4-525e-4a84-8f91-9a09e019cf19	stock_counts	create
5fea6920-8f98-4f4b-8626-1fdf37224dab	damaged	create
99f6aa99-e5b1-4459-859b-1464a6d4b339	suppliers	create
e96bf5be-1cd2-4724-9d77-059379b2c85d	purchases	create
9cb438a6-acd2-42e3-bcfe-e880dcccb202	pos	create
57d8b55d-9162-4b26-ad51-87fc1b8e009a	sales	create
36e45620-ed8a-4a5e-94e2-1b9fad35fa2c	customers	create
7264946f-064d-491c-b5a9-d4e5b3995684	returns	create
1a6a1080-2a9b-47ea-8137-8d864930fca9	exchanges	create
b85939f5-7573-4836-a50a-4bafa095c320	shifts	create
c5a91ac5-b09e-4629-902c-add64e2281b1	expenses	create
b3bf6fd1-dc43-480c-823c-2516b077c36b	income	create
aca1e5e1-daf4-4d30-b0da-cb89dbc0b4ec	cashbox	create
91dbac8b-2882-4606-b691-e58551c49789	branch_accounts	create
32368a0a-ed56-4597-a9da-531d7f494930	taxes	create
b64a0d55-e254-4afd-8d60-5232a78a688a	profit_loss	create
d15539b3-2f7b-4854-a214-b80293051c2c	employees	create
37a4f75e-7140-4afa-a9fb-ecc5a11fb424	payroll	create
25601515-c472-4e2c-8c0e-f964d9165e61	commissions	create
6b1f70a4-1d12-4491-91a6-66fd12be0c3d	reports	create
360c17c6-4a2e-4d17-ac7e-5f95b201f203	branches	create
e567632f-2dcf-497d-b7d3-f1db20bc2a5f	users	create
0a40763b-a8e9-4c9f-92db-f50d544116ba	roles	create
a59fea33-1ea6-4f73-bbd7-07cdb88e0088	audit	create
ff2c0419-fc5a-411c-979c-f77e0fc3010b	settings	create
57395e7a-f6f7-4266-a767-9173c069061d	dashboard	update
d34d09b1-0cd9-4300-acfc-65b36b540054	products	update
c58fb4c4-0862-48cd-b88c-cae139f42bcd	categories	update
33617902-cbc9-4534-b8fc-753dc7dff7c6	inventory	update
77887b70-f418-4592-9496-832545531e9e	requests	update
b399a1a9-7909-4e5d-9500-bc9e5a6cc060	transfers	update
7ce856e1-876d-4362-9f4a-e03845b3b10f	stock_counts	update
4e70e3cc-8ebc-4771-beab-e087c367bb98	damaged	update
c46716a2-5886-45f9-9ca7-c4642232c82d	suppliers	update
8f84152e-8180-4e7c-9087-151696fe32a1	purchases	update
9a6964ca-99f6-410c-9084-27da62f914a5	pos	update
1c4e1517-926d-4812-b0ff-c702aedf557d	sales	update
e48002ec-df46-40d7-ac49-8f827473b714	customers	update
4feddf96-5250-4d9d-bb1d-6e9be1ad12c4	returns	update
35d04aa7-293c-48d8-8f4a-f45e42ac3fd8	exchanges	update
856b822a-968c-4a32-bee9-7c5b97dc61e8	shifts	update
588b9435-65a9-4a92-a6ab-c87d7149f45e	expenses	update
9496adc8-822f-4345-af3b-86c544573708	income	update
dd14713f-eaaa-40f1-8bc2-4321dcac5f49	cashbox	update
39067532-7d20-4939-a6be-466a7544e373	branch_accounts	update
5fd38f0d-ba29-4ba1-b8d8-4862634548fa	taxes	update
5744912d-87d1-4835-aeeb-ddeb8994791b	profit_loss	update
7c789b57-75ec-423b-ac4f-d461920982f5	employees	update
c68aa999-f49b-4849-bb36-f27de0414f05	payroll	update
604ee057-b13f-49a3-89bf-3fe40b25b27c	commissions	update
f6fc3630-33db-47ee-92fc-f93cafc40cb3	reports	update
2fa7627f-822f-4954-9f77-7627e3f129e0	branches	update
aaa0b8f7-9fb5-4113-8184-22307408e3b2	users	update
10024ef9-4172-431c-aced-62881a2cf617	roles	update
7d024707-f564-4b7e-b9f7-fc2455d9894e	audit	update
3d89def6-0258-4cdc-8149-05ac56cb993f	settings	update
3ac6e5e7-51c2-41c3-9d51-95afe51eda47	dashboard	delete
20210db0-6ec2-470b-b6be-e9d162de243e	products	delete
a95b69ae-159e-425e-8f04-86fc50ee9e4b	categories	delete
7507750c-c339-4ee2-97cc-2452bcad7407	inventory	delete
ae5ce818-86fa-4a85-b06d-84923bb86d89	requests	delete
a7623d84-7df3-49f2-8369-50fc365dba85	transfers	delete
574ab7b1-8694-477c-bc7b-11e2818671e0	stock_counts	delete
77035cca-de49-4630-861c-c800d09839b6	damaged	delete
b267c094-4003-400a-ae96-b121a91c7e1e	suppliers	delete
39fed7a5-1e3f-412d-a6cf-cf9f8144a9ae	purchases	delete
87ace18a-5542-4528-b809-cfbfbe0bd518	pos	delete
16d13c92-706e-450e-b2ef-1c69a75b34fa	sales	delete
6b07a29f-8b42-4ab0-a6c4-ba53daf2cf87	customers	delete
1c74c6aa-a718-4f57-bfea-bbb40ce67981	returns	delete
2bbf85c6-454c-470a-ba37-ba82bc8210ce	exchanges	delete
801abc36-fd80-4419-ab4c-d25b5de31092	shifts	delete
0dc1d428-3550-4855-9dee-7c3ca52ed1fd	expenses	delete
e90991ca-e03d-4567-b0f7-9c0f8fd862a4	income	delete
eb8a572c-0403-444c-bf44-6af9422125f9	cashbox	delete
b9b4ffb4-0f7c-4c1e-aa6a-476903e353b4	branch_accounts	delete
1d5cdeb5-1608-4ce8-8d80-b6480c7a9784	taxes	delete
61f5c3c2-87cc-4fa1-b7b2-2599c0002128	profit_loss	delete
c13154d3-1b36-491c-8b1d-c927a5005f90	employees	delete
6f77f77b-2cf1-468a-bfc1-5a532262a994	payroll	delete
03f0773d-3067-40fe-8db8-b679ee4aed7f	commissions	delete
6faf8e2a-7c87-4a39-90d0-6b8bc4df2062	reports	delete
fae77095-1840-4f7a-a755-9e4c9f841f4d	branches	delete
1e02f1eb-0289-4919-966c-6660538994e1	users	delete
f025fe8f-ef2c-413e-9c75-7819fffe5db5	roles	delete
299ed971-550f-4480-9751-b1488d2cb2e3	audit	delete
d0655fed-7390-4716-a43f-25f25128008a	settings	delete
ed519d84-8901-4f10-9a4c-aa809de16ce2	dashboard	print
0a19916b-0a2e-4a5b-8f70-6bde1509603c	products	print
c6496372-b265-4d49-b19d-693979a17490	categories	print
be16bfd5-9d03-476e-80b8-55e4f1a612ae	inventory	print
8c4a6365-28c6-4190-a323-e477a647c6dd	requests	print
13cbc155-d3fa-417e-b5fa-7937f80e63ab	transfers	print
04c9787a-7501-449b-b951-8a7d18ba0378	stock_counts	print
b7dcc95c-f5a9-4d53-893b-121a5bcb4189	damaged	print
1165a967-b674-49cc-a9a7-c1e01314c40d	suppliers	print
4e718802-b2e2-4b90-b731-e039a83f8437	purchases	print
540d7f21-bb2f-4ec2-8ff3-93d7ddb2cafc	pos	print
12a8d917-2267-4d89-9100-b1d13d97c721	sales	print
bde84374-d4de-446e-b970-19e86ea96cbd	customers	print
34cd9607-aca8-4703-a79d-9883cf9fbd58	returns	print
bd1a4870-caca-4526-b861-f3eaf6130972	exchanges	print
4aa64e72-e6b7-46bc-bf06-ffc40d1215e8	shifts	print
dd9a295d-0589-4510-9517-cbdf8b70dc89	expenses	print
d2668617-7bb0-4dd6-b506-83d7caa19896	income	print
7afcf031-b197-4aa0-9029-fd713dd7e05b	cashbox	print
0e024346-3ae4-4a16-b23f-ea9f3508b837	branch_accounts	print
6c3b8019-4446-45c4-b0a6-0b8ce2e2a1f6	taxes	print
f5bfd36b-1707-4e3c-8dd5-2439295683f3	profit_loss	print
0239c8de-541f-47d0-ab1b-502fd2b5f3cf	employees	print
48993220-8a3c-4cb7-91e4-14147a173997	payroll	print
d4f6560a-2d4a-4498-ae6d-98f7694fd528	commissions	print
497a55fe-a046-4392-9fca-d8a379e8e88c	reports	print
1dd1a748-4ec2-42ee-a167-cc4383407de6	branches	print
9e7cf311-9a9f-4c21-a152-4f69b8037d90	users	print
4644d184-b6f2-4b66-b27f-42474c090026	roles	print
dddc8a2f-aecd-462d-adc6-dec294a89509	audit	print
feeefe6b-97a4-4579-9a21-f19f53b2e5e2	settings	print
20c947ac-906a-46e8-a8b0-4f3e85241eb7	dashboard	export
aed7b841-2a73-41ae-952d-7e15a626999c	products	export
1141c2dc-e745-4bc5-b5e2-bd469dc51b2d	categories	export
c4e1e821-2d64-463c-b8b9-d0959a229651	inventory	export
7a6eedbe-0fe8-4201-9b80-74cf847a0ad0	requests	export
3a9cd1ee-590e-439e-9424-46a81e673704	transfers	export
4d765f5a-eefa-4ec8-82e0-9678f8183078	stock_counts	export
f90b39f4-2613-473a-ab0f-ea2bf779ec2b	damaged	export
d42a835c-5858-44fd-ae58-149729c8efbb	suppliers	export
3c428d4f-6344-41e4-ab49-ad4a7b9995b0	purchases	export
f13461b8-d52e-4c03-ad0f-6f01bcaeceb4	pos	export
31bac17e-efd0-46eb-a938-5f7abae2a065	sales	export
69e5a53a-7ef1-4d65-b1a6-892ec5869a18	customers	export
a8b73ea3-7240-4c05-8e9c-0f907eeb6d23	returns	export
455c6a45-0f53-4fa5-aa63-47acd213a9c2	exchanges	export
4cdc92a1-b658-40ab-81b0-d32f7e7f0a2a	shifts	export
c82d9047-1077-4d78-bbd1-591503363f4f	expenses	export
2d48095e-35d6-44cf-a6fa-0d8cf51c1255	income	export
a3d83366-9b09-46e3-9662-524834307cbd	cashbox	export
f6de0163-9bc5-406b-bd6f-db8f1180fe1e	branch_accounts	export
57c658c7-369c-4003-928b-ba26b3efbb52	taxes	export
149b8cdf-47eb-4fa6-96b5-45a3871d5822	profit_loss	export
f44533bc-9409-4931-b988-ef218d9c6d3a	employees	export
18d6be91-6f9a-4c7b-9563-10b9db7bbd6a	payroll	export
0a60325a-8701-4904-b209-203276fe8be0	commissions	export
931d3625-b3ef-42cf-837c-2d6537fb0c1e	reports	export
82aec193-ab52-4e78-9317-52f5541d2310	branches	export
ab29de77-d9fc-485b-a5ad-1183cf01fe52	users	export
2104a682-2d2f-47e8-b310-28b08922930d	roles	export
7d49340d-d119-4283-81a7-dac2de05854c	audit	export
447a7390-eaf8-481d-81de-955ee9144ecd	settings	export
c341c79f-4ecb-4c6a-bd8d-6f81ddd5dced	dashboard	approve
52fb9ed3-bb0e-4c78-96c5-8a32a4ec119e	products	approve
335e854d-1381-4cab-96b0-73685bda419d	categories	approve
f37fa9d7-b835-4000-b086-8658ffcde138	inventory	approve
1b61351c-f377-4b1b-9e5b-8419c038850e	requests	approve
c02f06f8-4295-4c01-9b40-871754664925	transfers	approve
96c11dfe-adba-48b2-ba12-4e9e5c6fe02e	stock_counts	approve
414526e0-45f4-4177-9bb3-cf7ce5d2e0cb	damaged	approve
ac0f7b28-ab11-4b1c-a8d5-315f8dcd4ece	suppliers	approve
3846695e-c027-4da0-8b1d-a6b191184bdb	purchases	approve
b16322c8-a93f-4d1c-977d-9d99f79530b7	pos	approve
9d4f707e-947e-4b49-a5f2-2595389909af	sales	approve
6ee96fb9-7f48-4605-9463-993c0cd4ae42	customers	approve
51c02415-a250-4879-a173-231d147ff0ad	returns	approve
01e92f19-2a1a-4a00-8034-7afe2bc8d8b7	exchanges	approve
690d0185-7e16-4f50-8b68-925c2f07a851	shifts	approve
ebfe7e97-dbd0-4281-9a9a-3934124d2662	expenses	approve
28352195-bb82-4ff0-b984-81823c3502b3	income	approve
67362403-f2e9-4a7e-8646-a468e8f3a877	cashbox	approve
de0e874e-db86-406a-b8f2-2fe2f76e0007	branch_accounts	approve
9323b46c-2262-446a-98f6-59202944077e	taxes	approve
e3ee8ec0-3344-42f6-bd7c-02bac7f0d6c9	profit_loss	approve
2fc4e85e-9b20-4387-a168-70eb9f439807	employees	approve
155c7f59-e040-4bc4-a6bf-6df9fe6c2b38	payroll	approve
9b5c865a-b5ab-4bbe-a0f7-82b9c7826ec4	commissions	approve
896052cb-5a1d-4fd8-9145-f437f5e64d3e	reports	approve
96950433-db39-4198-ac5e-3053c2081cc7	branches	approve
1a7196cf-9d87-4430-9d20-d4f6104f14cd	users	approve
5b640714-92c8-4deb-b56e-37d51829dabb	roles	approve
c04aacd2-96c2-4e95-bacc-88b2e07c6ef6	audit	approve
25db594d-94dd-4332-8ab1-197f0cc4d447	settings	approve
0f58cf8d-b0db-4024-985e-5c8c8e413c93	dashboard	cancel
8fff6073-8e89-4ab8-98eb-c29138e03827	products	cancel
f3db6130-bf80-4b72-8d6d-bca6717a0b75	categories	cancel
3a4e720d-7fc6-4dbc-8a39-ea61fe2f7d75	inventory	cancel
ea6918ce-441a-4542-8bfe-39cf13037a9f	requests	cancel
e2388f5e-1337-49ec-9a93-4f7d3de8867b	transfers	cancel
3bca7fd0-6d77-46cb-a06d-3e87139737b5	stock_counts	cancel
579fdde8-fe6c-4aa3-b53f-a232e6f8c56a	damaged	cancel
c9faa91d-918a-4bf2-926d-cf9da3944cce	suppliers	cancel
9ae6ed4e-41d2-4d1c-9c46-14880ce1d475	purchases	cancel
3fa78778-bdfc-4129-9da9-425711b5c13b	pos	cancel
93538e01-9cea-466c-ad06-f3388fbb71cc	sales	cancel
c0871208-144b-4d8a-9a78-e905f34648fd	customers	cancel
e0429b99-cbc9-4e8e-9812-3295652c1aa9	returns	cancel
e123f5b2-e1d2-4a9e-ac74-039e0a7e5c18	exchanges	cancel
c31eaa69-c5f5-4fe3-91c8-cd4d2ad8d874	shifts	cancel
d0146e1f-06aa-4b55-ad37-c9270763bd70	expenses	cancel
0aa5ae17-d804-451d-beef-db95d0212bb9	income	cancel
81f334a9-6cc8-4377-92f9-560aedae8468	cashbox	cancel
acea5608-e353-4f9c-8cce-3dcbef376b42	branch_accounts	cancel
335921d5-8970-479f-9015-e01de9b5d408	taxes	cancel
c65be18e-0e57-4709-a4c6-0cb1ac2f2985	profit_loss	cancel
84b5c071-e4af-4f2b-8848-63a4b85f3015	employees	cancel
85fceec6-294f-417c-8fee-d210318982bf	payroll	cancel
ab8731f7-383f-4ef9-8582-a01edb2b4473	commissions	cancel
4f507cb0-b354-41b0-ad6d-635e3c97d632	reports	cancel
38ce54ab-f596-430e-b91e-845ab885a8f5	branches	cancel
859d63df-1df4-49a2-aac2-3031b24162b6	users	cancel
e97ca1b3-b176-4211-86e6-092ec4e47b18	roles	cancel
cd5dd77f-5582-44d3-a69d-7022ef122678	audit	cancel
eeebf39a-8306-40fa-9f67-00c43bc35fad	settings	cancel
f8727703-2a6d-425d-b926-7429f8a819e4	pricing	view
60ee9274-4b0e-4331-a670-7a7a9ae55191	pricing	create
d3114332-cedf-418a-ae25-22c4a90953a0	pricing	update
c9500745-6c99-439a-a637-654e3f453a4d	pricing	delete
4109558d-d453-40fb-9db4-5a67c0c1395c	pricing	print
4ff6b3ee-5188-4ab2-97a5-851a9fbc6871	pricing	export
8412a5f6-b4a3-4a62-83ee-8071123d7c72	pricing	approve
2349496e-1373-481d-83bb-7bdd79543509	pricing	cancel
aea0d97c-7a9f-4ba0-b608-10f2ef4ec412	accounting	view
d07e0c31-575f-432b-8a70-8b66e22c06f1	accounting	create
56de5430-9538-45ce-b428-bbef565c2c79	accounting	update
a084d420-3dd1-40ba-b7e9-74b0bdc41e75	accounting	delete
f74eb6fe-6c38-4657-b88f-2bb6c5ade721	accounting	print
35f2a0e5-54ff-47a5-876f-6f8b7b6c27ef	accounting	export
a66b5b93-71af-4ea2-beef-3957b01f76cf	accounting	approve
9e67cd90-9c5c-4fcf-9d3a-0f84a96345fd	accounting	cancel
fe8ac5ff-20a2-403d-a2a2-4ddea53f87ea	vouchers	view
923437bf-86bc-4a4e-b05c-c65cf56ef907	vouchers	create
ba0b6cb6-50a6-45b1-9d28-ecaa7609a5b3	vouchers	update
5e0d9134-1e27-4d2e-9c51-24412e9d2ecc	vouchers	delete
c2e46390-ff88-48df-92e5-85ac76f4a7fd	vouchers	print
c65b3ec5-6f83-4a11-a32f-94d80841b5a5	vouchers	export
75564e7d-dca2-41e4-ab34-eb4fa0b57719	vouchers	approve
2a6d34d3-68d9-4c32-83df-42623af50fe7	vouchers	cancel
d4fe964e-3e7e-4b6c-a4f9-7db54f1763d1	cheques	view
69fa4899-1a15-4196-8f98-58a7aa4d99de	cheques	create
54b7b8b1-eb20-43d1-aebf-f96d3dacad80	cheques	update
1b9f3b37-367e-4f00-b1d8-3d97b9d01d6e	cheques	delete
d6cffac1-d345-49da-b861-f42d98e95e01	cheques	print
e269c149-16b2-4936-a2db-6c0e044301ab	cheques	export
0d082f86-d593-472e-80d3-c04130e661e0	cheques	approve
6520c03e-ac88-43a2-93d2-4a4424c808d1	cheques	cancel
061e07b5-6e57-4635-92a8-030c18891b6f	fixed_assets	view
a0445e8d-bc7d-4d18-b6b2-eda7c50b82c1	fixed_assets	create
731210fb-2efc-4a18-87d3-5ecbbd168f5d	fixed_assets	update
287b5c02-be61-4bec-9079-990303c0b281	fixed_assets	delete
9dfce525-78d7-43ba-ae23-c55a21d22bd2	fixed_assets	print
1e793dd8-0c86-4d19-80f0-5aab019ab441	fixed_assets	export
2c01f6ec-76c9-4cfd-8f29-969b292b5bd0	fixed_assets	approve
dd0a36a1-1100-40ab-8a26-1850f7e7de0c	fixed_assets	cancel
55552f94-512b-455c-bf7e-046aa7d6a9c8	budgets	view
2662a9d8-b18f-4baa-8d2c-7e0df2fc0b88	budgets	create
aff75587-8fa1-4220-998d-a66ddd726e94	budgets	update
02b503a7-b2d1-44f2-b244-de948fe11853	budgets	delete
bca27f71-13da-45e9-aac3-76d5658f96b9	budgets	print
b29d0531-ca1e-46a8-89b4-50aa9bff3189	budgets	export
56255423-0142-41d2-a109-bdcf26995119	budgets	approve
d6ea92d3-5ddd-44b2-8607-08a268f1d26a	budgets	cancel
1daef2ec-1f99-4f62-aba4-f4c44555f2a4	stock_adjustments	view
584ebdb6-55dd-42a4-a7b4-9f5f3d379f0a	stock_adjustments	create
18c1dfd2-2a77-4e9c-a642-db1496723d6e	stock_adjustments	update
db9dc48e-8140-4e94-9950-b06c9ee07f15	stock_adjustments	delete
acb6a0c5-8988-48e3-afa4-25e54e83a0a0	stock_adjustments	print
4ae553fa-f5b0-4e50-bf3e-9da934784eb1	stock_adjustments	export
d5879f9c-11ba-48b6-991a-558794eb0790	stock_adjustments	approve
01317097-388d-4a45-859c-44523dedb22e	stock_adjustments	cancel
e7678a2a-fed2-4a3c-ac9a-d9135eaaae5f	currencies	view
75cd0b9c-99ba-4304-a841-fad3cf8e938f	supplier_bills	view
432719c8-efad-4c98-8877-6bf5164e21ea	party_notes	view
d9e657bc-12be-46ac-9210-2ca28ccb4174	fund_transfers	view
a5f9a40e-7db0-46a8-80f4-61693bdc1717	bad_debts	view
3f5a135c-3cc7-4953-83b0-5d921640bfe9	loans	view
c6a3682e-7dad-4491-b341-dc61c51b535f	custody	view
62e4a9c5-f25d-41a1-9803-29e039ebf928	zakat	view
221fae93-8f70-44c3-8729-cd0bab6aca0f	vat_returns	view
4c2198ac-2451-4a6e-9018-81b901b4e968	amortization	view
54d55d13-34f5-4a35-9eaa-994ab44949b1	sales_orders	view
c40fdd11-af3b-48be-b9db-47f25f6bd9fa	purchase_orders	view
2faa59f0-ee5e-4411-b59d-91f10e0098f6	attendance	view
479756f4-0099-463d-b512-e289d4570ef7	leaves	view
bc84ed9c-af07-4381-91f3-cc662426ecc7	currencies	create
b027c6d0-45e5-4c92-8609-759dec2cbbd2	supplier_bills	create
aaccbe3c-0e94-44a1-bddf-9e2be68c4188	party_notes	create
8ee0901e-29a1-43bb-8984-88db4ed81f75	fund_transfers	create
cca953d8-b0e1-4c14-a967-a9885cc13199	bad_debts	create
372c6bec-3646-4a95-ba68-f322ae5f40b4	loans	create
6604406c-b9f6-48b6-a4cd-e90cee653eda	custody	create
2aa49e12-8472-4ae8-9e49-5405bc30122f	zakat	create
28d1586f-8568-4327-b557-257c81491ac6	vat_returns	create
0e39e7a7-92d4-4785-a423-99e3c66488c0	amortization	create
a87b2d35-cd30-4626-9c9a-43021d07b5d0	sales_orders	create
21265439-cd93-4970-b9cc-2b648f93f2ba	purchase_orders	create
5c67f844-0727-4f66-9312-b5239bb0b472	attendance	create
0bfc03f1-6975-43b2-a4ca-4f7cf463d27d	leaves	create
598280fc-c6d8-42f3-887e-80b67a184d23	currencies	update
b7319f5f-6589-4a70-a389-573761a7eb24	supplier_bills	update
2ad186de-fe90-4033-912c-8142c7615504	party_notes	update
fe89f676-d9ca-4f8d-acb7-faa283d11f25	fund_transfers	update
07eb4cdd-55dd-4b70-b5d7-42b84d1973ef	bad_debts	update
3282dc40-3bea-43d1-878b-1853c5b198f7	loans	update
bb48f11b-1f2b-43d7-a144-603b71c919de	custody	update
bc9b986e-fabb-409b-aaa1-895459084a5e	zakat	update
26248ce4-59d1-4c6f-bdfe-6b6dc755f72b	vat_returns	update
b9569718-9414-4492-9d22-d77204674378	amortization	update
3b281585-31ad-4a8d-9c84-d78c90ca9333	sales_orders	update
e03a8ae4-979f-4ba5-94f7-b87ef4305e41	purchase_orders	update
b411c850-d813-42c5-9d41-95914f669dee	attendance	update
190a3e9a-8f85-482d-af8f-da118c4fea78	leaves	update
3034b2fc-e3ec-492c-958a-0f5ff754362a	currencies	delete
a0ee45ae-a73c-49e3-a6ea-c24ba756666d	supplier_bills	delete
61adb2e8-30fd-419f-b410-df4ce899e86e	party_notes	delete
c192f9f6-9d13-460b-a761-6d3df3260c9a	fund_transfers	delete
e0576a38-c36b-4a38-9f16-ce55a880b527	bad_debts	delete
b28d225e-dd31-4449-8696-c91772cceeba	loans	delete
ecb5781e-bb32-44af-834f-7c851d493ced	custody	delete
84a16177-0ede-4a7f-b887-2ddbc6ce3a45	zakat	delete
19625fb1-8dc1-4ae3-bcbf-bad83400dafa	vat_returns	delete
d44260e5-81c2-4ea5-8133-bcd9ecb65f67	amortization	delete
f9f11674-6df4-49f1-9a7b-bd66484b65ef	sales_orders	delete
a604cb89-d53d-4d86-b81c-b99fd3c79d62	purchase_orders	delete
9a1d9e10-e3ce-4b9c-9c48-2b59cb53ac40	attendance	delete
6b0bbac5-20e0-40e6-8353-5bc58f123207	leaves	delete
1e1badd9-00fb-49d9-ad3c-f70c01ba6542	currencies	print
1f953b20-5a27-4351-bd7a-52ca79924320	supplier_bills	print
ae444541-7181-44cb-9aa2-8839853c8d8b	party_notes	print
fc04db6f-68c2-4a01-8940-8f9c4a944934	fund_transfers	print
2d19416c-1b3b-4b12-b19a-a56582ebcd47	bad_debts	print
352fddc7-0b5b-437c-8208-0fc04b084bba	loans	print
12ecc80b-eff3-40d6-85dc-83076fbce77d	custody	print
bf8b7198-20c3-458b-bcf9-9fa9324856d4	zakat	print
6d48ded0-6060-454a-a9b3-103dbf0a8d0d	vat_returns	print
6a27e0ae-e382-47e7-9c89-32ff878031a0	amortization	print
d517c32a-3bf0-4bb4-a387-f6acdf0fc663	sales_orders	print
0582dadf-0ed9-454e-8ac5-7a4b16867910	purchase_orders	print
261af01e-859a-4647-8a4d-00e8538539ec	attendance	print
03f3e3b9-9e02-40e2-ae8f-451a3c83f69b	leaves	print
44efb53f-0990-4fd9-bd58-84d40f261c29	currencies	export
ae9fa924-2463-451c-93e1-387f6e7df572	supplier_bills	export
f348d7cd-1b87-411f-92f5-78c8a81357e9	party_notes	export
32b1b394-f782-4d23-ace6-91b7888bf406	fund_transfers	export
ecef59aa-ac81-4c29-a775-0206e0ea37dd	bad_debts	export
7e79be3c-4eea-45e9-85c1-f7152b9d441c	loans	export
856a4d88-133c-4b2d-8634-82137b1f8929	custody	export
1f6ef74c-24bb-4fd2-b0ca-0677e09978dd	zakat	export
8cdcf4d2-21ae-48b7-9fe3-31cb7dd5161d	vat_returns	export
1fa7756f-2a72-4340-9165-5404ee1f0d12	amortization	export
5a75634b-e90f-4940-bcf6-bfce319d1160	sales_orders	export
115bb87f-a64f-413e-bf91-e41c8adca1ac	purchase_orders	export
7ba1674c-1b4f-4c87-b7a8-a92f0fbfa9a4	attendance	export
a0a7b1ef-1b26-49a1-bb32-9570eab95ea6	leaves	export
5c7054eb-4a9e-4426-a57e-45f6f4159ae3	currencies	approve
90097b39-33ae-48b8-a8da-7907e3f169bf	supplier_bills	approve
42ab07bf-72ef-4349-a4f2-f075c5b9d89b	party_notes	approve
d541cc76-ce57-4a17-8018-03c81c02bc78	fund_transfers	approve
75ce8716-2b09-4b05-85e0-5fb519d7c92b	bad_debts	approve
d309c1ee-e768-40a0-b7a3-f9beb24e7bab	loans	approve
d0e59e1b-60bd-4370-80a7-103fe3e0279f	custody	approve
38894bf4-da50-4589-a905-ff501bb30172	zakat	approve
75028c6f-a264-4fff-bb81-d6b4a58bb897	vat_returns	approve
2795bcfa-d66b-4b5e-b40b-858e241bbbb2	amortization	approve
58c4e0b4-f51e-44ed-9a33-13928d85fcb6	sales_orders	approve
f34b0a58-9b5a-4db2-ad5e-724ba784e931	purchase_orders	approve
04759619-0310-4075-9ccb-221569bca560	attendance	approve
2ecfc51a-6031-4015-87de-2b16b076aa35	leaves	approve
347b7e28-e31f-4fa0-b416-4f40da14a1bb	currencies	cancel
1f1d1e2e-d748-4cc8-9edc-795d644af99c	supplier_bills	cancel
d4f4fa3c-87bf-449d-bb21-d1e5a72d92d5	party_notes	cancel
08a7d138-b591-40a6-a200-d6d7b1730dba	fund_transfers	cancel
723e1dac-159b-4409-9599-b9b85e6b2b16	bad_debts	cancel
254b71a2-0f63-4cce-868d-c353d4b268b3	loans	cancel
ea0437cf-93a0-46c3-81bf-304c29810c89	custody	cancel
8c62410f-23b5-4b94-90cf-c96e3731b5ee	zakat	cancel
c0770f3b-d633-4213-a464-661d9d0b8919	vat_returns	cancel
e82d2564-9568-4f05-85f2-6ea5aef642c5	amortization	cancel
81198556-c309-468a-b01d-df2dccfe5afa	sales_orders	cancel
4a6efde3-18ca-4f2b-ae78-6e05e77f5d73	purchase_orders	cancel
40108c2d-fe0e-41c2-8324-21e377e3672e	attendance	cancel
e238109b-8b1f-4a05-864c-22037b7869e6	leaves	cancel
87206634-c21d-4882-abba-1b44a96f8389	costs	view
0f3d016b-98d8-4026-aab8-e71d613b4e8b	wholesale	view
0b76b13f-5925-4432-a8fb-e720869e7754	online_stock	create
faaf2edb-64dd-4dc0-9a93-ab6cd2aeaaf6	gifts	view
ff162478-1310-49b4-8c73-c8e661798940	kiosk_permits	create
651b264f-7c01-42cb-b352-36340acfb5f4	kiosk_permits	update
2eba9c5f-8926-403a-88c5-44149db0ea45	gifts	create
da2cab0a-233d-43ea-a7c1-9a3d3973008d	online_stock	view
cf1be2d0-8d4a-4834-aba2-f876f0d94bb8	kiosk_permits	view
79c1183f-6130-492a-be0d-b40f973dac41	gifts	update
880682ef-f4f6-4709-838f-58d668ad272d	sod	update
02f20be0-1a33-4263-ade0-bfb44795d690	sod	view
5a75a29f-5a4f-4d8e-806e-601c00a065a7	discounts	approve
e219a01d-602d-455a-9bad-42d2ab6797eb	analytics	view
96b932fc-9476-4627-97bb-7c92f064a81c	complaints	view
6a0cd19c-8519-4253-b65d-f6d545915cf3	complaints	create
1f67433b-0317-4a75-996e-75f78d5392fe	complaints	update
41da7f4e-c4da-40c3-bbba-2d72187c387d	complaints	delete
342ffb01-eef2-49d4-8a40-5d1d7d075644	complaints	print
7aaeac1e-af33-4cbc-9b87-e3b1abd46751	complaints	export
2a1f09aa-c194-4d66-bda1-20c051a8d22a	complaints	approve
3f14edf8-8563-43be-8e62-ada527086c3b	complaints	cancel
58d96f34-3f8a-4fb2-82fe-df9169b41f30	sales_chart	view
d533681c-1349-4bd5-ab32-edef804e8990	notes	create
23faf32f-a496-4208-801f-e2f2bf12c8ea	notes	update
b7f6fe30-cee9-495f-a59f-191e39b9bd12	notes	view
48f40b7c-e7c3-47d8-b7f9-9750cd356b34	notes	delete
\.



--
-- Data for Name: roles; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.roles (id, code, name, description, is_system, all_branches, created_at, updated_at, created_by) FROM stdin;
88fef395-7c9e-48d3-a8a3-681ad4a0e528	super_admin	مدير النظام	صلاحيات كاملة	t	t	2026-12-20 23:20:58.236836+03	2026-12-20 23:20:58.236836+03	\N
3683891d-7774-4da8-a911-d99cca54b563	head_office	الإدارة الرئيسية	إدارة كل الفروع والمخزن	t	t	2026-12-20 23:20:58.236836+03	2026-12-20 23:20:58.236836+03	\N
dee400c3-0b5f-4e48-869d-32f42ffe3096	accountant	المحاسب	الحسابات والمالية والتقارير	t	t	2026-12-20 23:20:58.236836+03	2026-12-20 23:20:58.236836+03	\N
d9f3439a-4c15-4059-af57-8339087035ea	warehouse_manager	مدير المخزن	المخزن الرئيسي والطلبات والتحويلات	t	t	2026-12-20 23:20:58.236836+03	2026-12-20 23:20:58.236836+03	\N
bcc2578e-0725-48f9-92c9-d02a43993be4	branch_manager	مدير الفرع	إدارة فرع واحد	t	f	2026-12-20 23:20:58.236836+03	2026-12-20 23:20:58.236836+03	\N
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	sales_staff	موظف المبيعات	نقطة البيع والوردية	t	f	2026-12-20 23:20:58.236836+03	2026-12-20 23:20:58.236836+03	\N
3f874866-ad21-4822-a537-5511e973d257	kiosk	كشك / نقطة بيع	بيع العطور في المهرجانات والمولات لكشك تابع لفرع	t	f	2026-12-20 23:20:58.495091+03	2026-12-20 23:20:58.495091+03	\N
\.



--
-- Data for Name: role_permissions; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.role_permissions (role_id, permission_id) FROM stdin;
d9f3439a-4c15-4059-af57-8339087035ea	b85939f5-7573-4836-a50a-4bafa095c320
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7e79be3c-4eea-45e9-85c1-f7152b9d441c
3683891d-7774-4da8-a911-d99cca54b563	7e79be3c-4eea-45e9-85c1-f7152b9d441c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	352fddc7-0b5b-437c-8208-0fc04b084bba
3683891d-7774-4da8-a911-d99cca54b563	352fddc7-0b5b-437c-8208-0fc04b084bba
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3282dc40-3bea-43d1-878b-1853c5b198f7
3683891d-7774-4da8-a911-d99cca54b563	3282dc40-3bea-43d1-878b-1853c5b198f7
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3f5a135c-3cc7-4953-83b0-5d921640bfe9
3683891d-7774-4da8-a911-d99cca54b563	3f5a135c-3cc7-4953-83b0-5d921640bfe9
88fef395-7c9e-48d3-a8a3-681ad4a0e528	42ab07bf-72ef-4349-a4f2-f075c5b9d89b
3683891d-7774-4da8-a911-d99cca54b563	42ab07bf-72ef-4349-a4f2-f075c5b9d89b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d4f4fa3c-87bf-449d-bb21-d1e5a72d92d5
3683891d-7774-4da8-a911-d99cca54b563	d4f4fa3c-87bf-449d-bb21-d1e5a72d92d5
88fef395-7c9e-48d3-a8a3-681ad4a0e528	aaccbe3c-0e94-44a1-bddf-9e2be68c4188
3683891d-7774-4da8-a911-d99cca54b563	aaccbe3c-0e94-44a1-bddf-9e2be68c4188
88fef395-7c9e-48d3-a8a3-681ad4a0e528	61adb2e8-30fd-419f-b410-df4ce899e86e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f348d7cd-1b87-411f-92f5-78c8a81357e9
3683891d-7774-4da8-a911-d99cca54b563	f348d7cd-1b87-411f-92f5-78c8a81357e9
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ae444541-7181-44cb-9aa2-8839853c8d8b
3683891d-7774-4da8-a911-d99cca54b563	ae444541-7181-44cb-9aa2-8839853c8d8b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2ad186de-fe90-4033-912c-8142c7615504
3683891d-7774-4da8-a911-d99cca54b563	2ad186de-fe90-4033-912c-8142c7615504
88fef395-7c9e-48d3-a8a3-681ad4a0e528	432719c8-efad-4c98-8877-6bf5164e21ea
3683891d-7774-4da8-a911-d99cca54b563	432719c8-efad-4c98-8877-6bf5164e21ea
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f34b0a58-9b5a-4db2-ad5e-724ba784e931
3683891d-7774-4da8-a911-d99cca54b563	f34b0a58-9b5a-4db2-ad5e-724ba784e931
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4a6efde3-18ca-4f2b-ae78-6e05e77f5d73
3683891d-7774-4da8-a911-d99cca54b563	4a6efde3-18ca-4f2b-ae78-6e05e77f5d73
88fef395-7c9e-48d3-a8a3-681ad4a0e528	21265439-cd93-4970-b9cc-2b648f93f2ba
3683891d-7774-4da8-a911-d99cca54b563	21265439-cd93-4970-b9cc-2b648f93f2ba
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a604cb89-d53d-4d86-b81c-b99fd3c79d62
88fef395-7c9e-48d3-a8a3-681ad4a0e528	115bb87f-a64f-413e-bf91-e41c8adca1ac
3683891d-7774-4da8-a911-d99cca54b563	115bb87f-a64f-413e-bf91-e41c8adca1ac
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0582dadf-0ed9-454e-8ac5-7a4b16867910
3683891d-7774-4da8-a911-d99cca54b563	0582dadf-0ed9-454e-8ac5-7a4b16867910
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e03a8ae4-979f-4ba5-94f7-b87ef4305e41
3683891d-7774-4da8-a911-d99cca54b563	e03a8ae4-979f-4ba5-94f7-b87ef4305e41
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c40fdd11-af3b-48be-b9db-47f25f6bd9fa
3683891d-7774-4da8-a911-d99cca54b563	c40fdd11-af3b-48be-b9db-47f25f6bd9fa
88fef395-7c9e-48d3-a8a3-681ad4a0e528	58c4e0b4-f51e-44ed-9a33-13928d85fcb6
3683891d-7774-4da8-a911-d99cca54b563	58c4e0b4-f51e-44ed-9a33-13928d85fcb6
88fef395-7c9e-48d3-a8a3-681ad4a0e528	81198556-c309-468a-b01d-df2dccfe5afa
3683891d-7774-4da8-a911-d99cca54b563	81198556-c309-468a-b01d-df2dccfe5afa
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a87b2d35-cd30-4626-9c9a-43021d07b5d0
3683891d-7774-4da8-a911-d99cca54b563	a87b2d35-cd30-4626-9c9a-43021d07b5d0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f9f11674-6df4-49f1-9a7b-bd66484b65ef
88fef395-7c9e-48d3-a8a3-681ad4a0e528	5a75634b-e90f-4940-bcf6-bfce319d1160
3683891d-7774-4da8-a911-d99cca54b563	5a75634b-e90f-4940-bcf6-bfce319d1160
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d517c32a-3bf0-4bb4-a387-f6acdf0fc663
3683891d-7774-4da8-a911-d99cca54b563	d517c32a-3bf0-4bb4-a387-f6acdf0fc663
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3b281585-31ad-4a8d-9c84-d78c90ca9333
3683891d-7774-4da8-a911-d99cca54b563	3b281585-31ad-4a8d-9c84-d78c90ca9333
88fef395-7c9e-48d3-a8a3-681ad4a0e528	54d55d13-34f5-4a35-9eaa-994ab44949b1
3683891d-7774-4da8-a911-d99cca54b563	54d55d13-34f5-4a35-9eaa-994ab44949b1
88fef395-7c9e-48d3-a8a3-681ad4a0e528	90097b39-33ae-48b8-a8da-7907e3f169bf
3683891d-7774-4da8-a911-d99cca54b563	90097b39-33ae-48b8-a8da-7907e3f169bf
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1f1d1e2e-d748-4cc8-9edc-795d644af99c
3683891d-7774-4da8-a911-d99cca54b563	1f1d1e2e-d748-4cc8-9edc-795d644af99c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b027c6d0-45e5-4c92-8609-759dec2cbbd2
3683891d-7774-4da8-a911-d99cca54b563	b027c6d0-45e5-4c92-8609-759dec2cbbd2
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a0ee45ae-a73c-49e3-a6ea-c24ba756666d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ae9fa924-2463-451c-93e1-387f6e7df572
3683891d-7774-4da8-a911-d99cca54b563	ae9fa924-2463-451c-93e1-387f6e7df572
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1f953b20-5a27-4351-bd7a-52ca79924320
3683891d-7774-4da8-a911-d99cca54b563	1f953b20-5a27-4351-bd7a-52ca79924320
bcc2578e-0725-48f9-92c9-d02a43993be4	d15539b3-2f7b-4854-a214-b80293051c2c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	eb25dc25-4c42-471c-808e-958cfb950207
bcc2578e-0725-48f9-92c9-d02a43993be4	7c789b57-75ec-423b-ac4f-d461920982f5
3683891d-7774-4da8-a911-d99cca54b563	eb25dc25-4c42-471c-808e-958cfb950207
bcc2578e-0725-48f9-92c9-d02a43993be4	4cdc92a1-b658-40ab-81b0-d32f7e7f0a2a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ed9a90cc-4275-42cd-ad58-7c2da467e8b7
bcc2578e-0725-48f9-92c9-d02a43993be4	c31eaa69-c5f5-4fe3-91c8-cd4d2ad8d874
3683891d-7774-4da8-a911-d99cca54b563	ed9a90cc-4275-42cd-ad58-7c2da467e8b7
bcc2578e-0725-48f9-92c9-d02a43993be4	ff162478-1310-49b4-8c73-c8e661798940
88fef395-7c9e-48d3-a8a3-681ad4a0e528	bf22c8e6-eebc-40df-a126-e162f779dcc6
bcc2578e-0725-48f9-92c9-d02a43993be4	651b264f-7c01-42cb-b352-36340acfb5f4
3683891d-7774-4da8-a911-d99cca54b563	bf22c8e6-eebc-40df-a126-e162f779dcc6
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	cf1be2d0-8d4a-4834-aba2-f876f0d94bb8
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6d903392-5c17-4938-90f0-dd09c26dce56
3683891d-7774-4da8-a911-d99cca54b563	6d903392-5c17-4938-90f0-dd09c26dce56
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2c796032-a738-4d13-a77b-ba869aa7a506
3683891d-7774-4da8-a911-d99cca54b563	2c796032-a738-4d13-a77b-ba869aa7a506
88fef395-7c9e-48d3-a8a3-681ad4a0e528	18289685-62c3-499e-9b34-b299a1157390
3683891d-7774-4da8-a911-d99cca54b563	18289685-62c3-499e-9b34-b299a1157390
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ce5bc54f-dcde-4196-a524-b22ed68a46e9
3683891d-7774-4da8-a911-d99cca54b563	ce5bc54f-dcde-4196-a524-b22ed68a46e9
88fef395-7c9e-48d3-a8a3-681ad4a0e528	06c4ab52-bbf4-42d3-b16f-c9078621d29b
3683891d-7774-4da8-a911-d99cca54b563	06c4ab52-bbf4-42d3-b16f-c9078621d29b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1848d29e-76d9-40ca-90dc-b501361de726
3683891d-7774-4da8-a911-d99cca54b563	1848d29e-76d9-40ca-90dc-b501361de726
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ed25f349-b288-4f80-b331-88f5d085b8da
3683891d-7774-4da8-a911-d99cca54b563	ed25f349-b288-4f80-b331-88f5d085b8da
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f8e70d4d-dac2-4b99-a092-d84bbf47799b
3683891d-7774-4da8-a911-d99cca54b563	f8e70d4d-dac2-4b99-a092-d84bbf47799b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	cdbf6b4c-fc01-47b3-8837-41ce5ba063e7
3683891d-7774-4da8-a911-d99cca54b563	cdbf6b4c-fc01-47b3-8837-41ce5ba063e7
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d9985ab2-10c4-4342-a159-ef7ec07c0cc9
3683891d-7774-4da8-a911-d99cca54b563	d9985ab2-10c4-4342-a159-ef7ec07c0cc9
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1384a771-b61a-4602-b296-193dd124c13d
3683891d-7774-4da8-a911-d99cca54b563	1384a771-b61a-4602-b296-193dd124c13d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	773f52bf-251f-4f3d-99b7-1eb5a7b93936
3683891d-7774-4da8-a911-d99cca54b563	773f52bf-251f-4f3d-99b7-1eb5a7b93936
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6f28915a-24ff-4df6-a45c-688d7bed2f8e
3683891d-7774-4da8-a911-d99cca54b563	6f28915a-24ff-4df6-a45c-688d7bed2f8e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f126ba99-3bb5-4929-9b2d-0e982a105297
3683891d-7774-4da8-a911-d99cca54b563	f126ba99-3bb5-4929-9b2d-0e982a105297
88fef395-7c9e-48d3-a8a3-681ad4a0e528	04bac37d-e47b-4795-ad5a-ec975f87cbd2
3683891d-7774-4da8-a911-d99cca54b563	04bac37d-e47b-4795-ad5a-ec975f87cbd2
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e3a17f96-3484-4fda-b3a0-e816b78c7dc4
3683891d-7774-4da8-a911-d99cca54b563	e3a17f96-3484-4fda-b3a0-e816b78c7dc4
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7a27dc03-2755-4c81-a208-2a8077f00ad3
3683891d-7774-4da8-a911-d99cca54b563	7a27dc03-2755-4c81-a208-2a8077f00ad3
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3274da6b-16c0-455b-9233-40b3a116d8aa
3683891d-7774-4da8-a911-d99cca54b563	3274da6b-16c0-455b-9233-40b3a116d8aa
88fef395-7c9e-48d3-a8a3-681ad4a0e528	faaad6a5-d26f-432b-8605-a9092d8c3252
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2caeefa7-a619-4a93-ab32-cf17fb8bf960
3683891d-7774-4da8-a911-d99cca54b563	2caeefa7-a619-4a93-ab32-cf17fb8bf960
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f87bfe06-5b40-4b2e-b1de-1a69a7ec54e1
3683891d-7774-4da8-a911-d99cca54b563	f87bfe06-5b40-4b2e-b1de-1a69a7ec54e1
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0248f756-71a3-49ed-9f5c-a437d8a72231
3683891d-7774-4da8-a911-d99cca54b563	0248f756-71a3-49ed-9f5c-a437d8a72231
88fef395-7c9e-48d3-a8a3-681ad4a0e528	09c0bd8c-da86-4980-84c4-831f5faae479
3683891d-7774-4da8-a911-d99cca54b563	09c0bd8c-da86-4980-84c4-831f5faae479
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6969e4ae-dc18-4af0-a950-3c66fd99587c
3683891d-7774-4da8-a911-d99cca54b563	6969e4ae-dc18-4af0-a950-3c66fd99587c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	49469297-7f78-41f0-8ce6-9cfdaded89c7
3683891d-7774-4da8-a911-d99cca54b563	49469297-7f78-41f0-8ce6-9cfdaded89c7
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7482ce79-4862-426e-b055-022b57f66a50
3683891d-7774-4da8-a911-d99cca54b563	7482ce79-4862-426e-b055-022b57f66a50
88fef395-7c9e-48d3-a8a3-681ad4a0e528	def53c04-2db6-434e-811f-fca7374cfd28
3683891d-7774-4da8-a911-d99cca54b563	def53c04-2db6-434e-811f-fca7374cfd28
88fef395-7c9e-48d3-a8a3-681ad4a0e528	851ebf56-72bb-4404-9d19-b7dc3be43143
3683891d-7774-4da8-a911-d99cca54b563	851ebf56-72bb-4404-9d19-b7dc3be43143
88fef395-7c9e-48d3-a8a3-681ad4a0e528	389a6878-c110-4542-a971-c8d57bc60206
3683891d-7774-4da8-a911-d99cca54b563	389a6878-c110-4542-a971-c8d57bc60206
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a5d0233c-68b1-4440-b898-258e4f8d1dc0
3683891d-7774-4da8-a911-d99cca54b563	a5d0233c-68b1-4440-b898-258e4f8d1dc0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	191d0f59-5775-4bfa-a439-6c3427695256
3683891d-7774-4da8-a911-d99cca54b563	191d0f59-5775-4bfa-a439-6c3427695256
88fef395-7c9e-48d3-a8a3-681ad4a0e528	52568c2a-3619-4d4e-96f3-d1ab29ddc099
3683891d-7774-4da8-a911-d99cca54b563	52568c2a-3619-4d4e-96f3-d1ab29ddc099
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b596a43e-1260-4575-b6e0-13362ab70321
3683891d-7774-4da8-a911-d99cca54b563	b596a43e-1260-4575-b6e0-13362ab70321
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ac2a0b3f-606b-4866-be8e-02a2e6577003
3683891d-7774-4da8-a911-d99cca54b563	ac2a0b3f-606b-4866-be8e-02a2e6577003
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b0790ed4-525e-4a84-8f91-9a09e019cf19
3683891d-7774-4da8-a911-d99cca54b563	b0790ed4-525e-4a84-8f91-9a09e019cf19
88fef395-7c9e-48d3-a8a3-681ad4a0e528	5fea6920-8f98-4f4b-8626-1fdf37224dab
3683891d-7774-4da8-a911-d99cca54b563	5fea6920-8f98-4f4b-8626-1fdf37224dab
88fef395-7c9e-48d3-a8a3-681ad4a0e528	99f6aa99-e5b1-4459-859b-1464a6d4b339
3683891d-7774-4da8-a911-d99cca54b563	99f6aa99-e5b1-4459-859b-1464a6d4b339
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e96bf5be-1cd2-4724-9d77-059379b2c85d
3683891d-7774-4da8-a911-d99cca54b563	e96bf5be-1cd2-4724-9d77-059379b2c85d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	9cb438a6-acd2-42e3-bcfe-e880dcccb202
3683891d-7774-4da8-a911-d99cca54b563	9cb438a6-acd2-42e3-bcfe-e880dcccb202
88fef395-7c9e-48d3-a8a3-681ad4a0e528	57d8b55d-9162-4b26-ad51-87fc1b8e009a
3683891d-7774-4da8-a911-d99cca54b563	57d8b55d-9162-4b26-ad51-87fc1b8e009a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	36e45620-ed8a-4a5e-94e2-1b9fad35fa2c
3683891d-7774-4da8-a911-d99cca54b563	36e45620-ed8a-4a5e-94e2-1b9fad35fa2c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7264946f-064d-491c-b5a9-d4e5b3995684
3683891d-7774-4da8-a911-d99cca54b563	7264946f-064d-491c-b5a9-d4e5b3995684
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1a6a1080-2a9b-47ea-8137-8d864930fca9
3683891d-7774-4da8-a911-d99cca54b563	1a6a1080-2a9b-47ea-8137-8d864930fca9
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b85939f5-7573-4836-a50a-4bafa095c320
3683891d-7774-4da8-a911-d99cca54b563	b85939f5-7573-4836-a50a-4bafa095c320
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c5a91ac5-b09e-4629-902c-add64e2281b1
3683891d-7774-4da8-a911-d99cca54b563	c5a91ac5-b09e-4629-902c-add64e2281b1
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b3bf6fd1-dc43-480c-823c-2516b077c36b
3683891d-7774-4da8-a911-d99cca54b563	b3bf6fd1-dc43-480c-823c-2516b077c36b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	aca1e5e1-daf4-4d30-b0da-cb89dbc0b4ec
3683891d-7774-4da8-a911-d99cca54b563	aca1e5e1-daf4-4d30-b0da-cb89dbc0b4ec
88fef395-7c9e-48d3-a8a3-681ad4a0e528	91dbac8b-2882-4606-b691-e58551c49789
3683891d-7774-4da8-a911-d99cca54b563	91dbac8b-2882-4606-b691-e58551c49789
88fef395-7c9e-48d3-a8a3-681ad4a0e528	32368a0a-ed56-4597-a9da-531d7f494930
3683891d-7774-4da8-a911-d99cca54b563	32368a0a-ed56-4597-a9da-531d7f494930
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b64a0d55-e254-4afd-8d60-5232a78a688a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d15539b3-2f7b-4854-a214-b80293051c2c
3683891d-7774-4da8-a911-d99cca54b563	d15539b3-2f7b-4854-a214-b80293051c2c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	37a4f75e-7140-4afa-a9fb-ecc5a11fb424
3683891d-7774-4da8-a911-d99cca54b563	37a4f75e-7140-4afa-a9fb-ecc5a11fb424
88fef395-7c9e-48d3-a8a3-681ad4a0e528	25601515-c472-4e2c-8c0e-f964d9165e61
3683891d-7774-4da8-a911-d99cca54b563	25601515-c472-4e2c-8c0e-f964d9165e61
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6b1f70a4-1d12-4491-91a6-66fd12be0c3d
3683891d-7774-4da8-a911-d99cca54b563	6b1f70a4-1d12-4491-91a6-66fd12be0c3d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	360c17c6-4a2e-4d17-ac7e-5f95b201f203
3683891d-7774-4da8-a911-d99cca54b563	360c17c6-4a2e-4d17-ac7e-5f95b201f203
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e567632f-2dcf-497d-b7d3-f1db20bc2a5f
3683891d-7774-4da8-a911-d99cca54b563	e567632f-2dcf-497d-b7d3-f1db20bc2a5f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0a40763b-a8e9-4c9f-92db-f50d544116ba
3683891d-7774-4da8-a911-d99cca54b563	0a40763b-a8e9-4c9f-92db-f50d544116ba
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a59fea33-1ea6-4f73-bbd7-07cdb88e0088
3683891d-7774-4da8-a911-d99cca54b563	a59fea33-1ea6-4f73-bbd7-07cdb88e0088
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ff2c0419-fc5a-411c-979c-f77e0fc3010b
3683891d-7774-4da8-a911-d99cca54b563	ff2c0419-fc5a-411c-979c-f77e0fc3010b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	57395e7a-f6f7-4266-a767-9173c069061d
3683891d-7774-4da8-a911-d99cca54b563	57395e7a-f6f7-4266-a767-9173c069061d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d34d09b1-0cd9-4300-acfc-65b36b540054
3683891d-7774-4da8-a911-d99cca54b563	d34d09b1-0cd9-4300-acfc-65b36b540054
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c58fb4c4-0862-48cd-b88c-cae139f42bcd
3683891d-7774-4da8-a911-d99cca54b563	c58fb4c4-0862-48cd-b88c-cae139f42bcd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	33617902-cbc9-4534-b8fc-753dc7dff7c6
3683891d-7774-4da8-a911-d99cca54b563	33617902-cbc9-4534-b8fc-753dc7dff7c6
88fef395-7c9e-48d3-a8a3-681ad4a0e528	77887b70-f418-4592-9496-832545531e9e
3683891d-7774-4da8-a911-d99cca54b563	77887b70-f418-4592-9496-832545531e9e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b399a1a9-7909-4e5d-9500-bc9e5a6cc060
3683891d-7774-4da8-a911-d99cca54b563	b399a1a9-7909-4e5d-9500-bc9e5a6cc060
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7ce856e1-876d-4362-9f4a-e03845b3b10f
3683891d-7774-4da8-a911-d99cca54b563	7ce856e1-876d-4362-9f4a-e03845b3b10f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4e70e3cc-8ebc-4771-beab-e087c367bb98
3683891d-7774-4da8-a911-d99cca54b563	4e70e3cc-8ebc-4771-beab-e087c367bb98
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c46716a2-5886-45f9-9ca7-c4642232c82d
3683891d-7774-4da8-a911-d99cca54b563	c46716a2-5886-45f9-9ca7-c4642232c82d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	8f84152e-8180-4e7c-9087-151696fe32a1
3683891d-7774-4da8-a911-d99cca54b563	8f84152e-8180-4e7c-9087-151696fe32a1
88fef395-7c9e-48d3-a8a3-681ad4a0e528	9a6964ca-99f6-410c-9084-27da62f914a5
3683891d-7774-4da8-a911-d99cca54b563	9a6964ca-99f6-410c-9084-27da62f914a5
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1c4e1517-926d-4812-b0ff-c702aedf557d
3683891d-7774-4da8-a911-d99cca54b563	1c4e1517-926d-4812-b0ff-c702aedf557d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e48002ec-df46-40d7-ac49-8f827473b714
3683891d-7774-4da8-a911-d99cca54b563	e48002ec-df46-40d7-ac49-8f827473b714
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4feddf96-5250-4d9d-bb1d-6e9be1ad12c4
3683891d-7774-4da8-a911-d99cca54b563	4feddf96-5250-4d9d-bb1d-6e9be1ad12c4
88fef395-7c9e-48d3-a8a3-681ad4a0e528	35d04aa7-293c-48d8-8f4a-f45e42ac3fd8
3683891d-7774-4da8-a911-d99cca54b563	35d04aa7-293c-48d8-8f4a-f45e42ac3fd8
88fef395-7c9e-48d3-a8a3-681ad4a0e528	856b822a-968c-4a32-bee9-7c5b97dc61e8
3683891d-7774-4da8-a911-d99cca54b563	856b822a-968c-4a32-bee9-7c5b97dc61e8
88fef395-7c9e-48d3-a8a3-681ad4a0e528	588b9435-65a9-4a92-a6ab-c87d7149f45e
3683891d-7774-4da8-a911-d99cca54b563	588b9435-65a9-4a92-a6ab-c87d7149f45e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	9496adc8-822f-4345-af3b-86c544573708
3683891d-7774-4da8-a911-d99cca54b563	9496adc8-822f-4345-af3b-86c544573708
88fef395-7c9e-48d3-a8a3-681ad4a0e528	dd14713f-eaaa-40f1-8bc2-4321dcac5f49
3683891d-7774-4da8-a911-d99cca54b563	dd14713f-eaaa-40f1-8bc2-4321dcac5f49
88fef395-7c9e-48d3-a8a3-681ad4a0e528	39067532-7d20-4939-a6be-466a7544e373
3683891d-7774-4da8-a911-d99cca54b563	39067532-7d20-4939-a6be-466a7544e373
88fef395-7c9e-48d3-a8a3-681ad4a0e528	5fd38f0d-ba29-4ba1-b8d8-4862634548fa
3683891d-7774-4da8-a911-d99cca54b563	5fd38f0d-ba29-4ba1-b8d8-4862634548fa
88fef395-7c9e-48d3-a8a3-681ad4a0e528	5744912d-87d1-4835-aeeb-ddeb8994791b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7c789b57-75ec-423b-ac4f-d461920982f5
3683891d-7774-4da8-a911-d99cca54b563	7c789b57-75ec-423b-ac4f-d461920982f5
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c68aa999-f49b-4849-bb36-f27de0414f05
3683891d-7774-4da8-a911-d99cca54b563	c68aa999-f49b-4849-bb36-f27de0414f05
88fef395-7c9e-48d3-a8a3-681ad4a0e528	604ee057-b13f-49a3-89bf-3fe40b25b27c
3683891d-7774-4da8-a911-d99cca54b563	604ee057-b13f-49a3-89bf-3fe40b25b27c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f6fc3630-33db-47ee-92fc-f93cafc40cb3
3683891d-7774-4da8-a911-d99cca54b563	f6fc3630-33db-47ee-92fc-f93cafc40cb3
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2fa7627f-822f-4954-9f77-7627e3f129e0
3683891d-7774-4da8-a911-d99cca54b563	2fa7627f-822f-4954-9f77-7627e3f129e0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	aaa0b8f7-9fb5-4113-8184-22307408e3b2
3683891d-7774-4da8-a911-d99cca54b563	aaa0b8f7-9fb5-4113-8184-22307408e3b2
88fef395-7c9e-48d3-a8a3-681ad4a0e528	10024ef9-4172-431c-aced-62881a2cf617
3683891d-7774-4da8-a911-d99cca54b563	10024ef9-4172-431c-aced-62881a2cf617
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7d024707-f564-4b7e-b9f7-fc2455d9894e
3683891d-7774-4da8-a911-d99cca54b563	7d024707-f564-4b7e-b9f7-fc2455d9894e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3d89def6-0258-4cdc-8149-05ac56cb993f
3683891d-7774-4da8-a911-d99cca54b563	3d89def6-0258-4cdc-8149-05ac56cb993f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3ac6e5e7-51c2-41c3-9d51-95afe51eda47
88fef395-7c9e-48d3-a8a3-681ad4a0e528	20210db0-6ec2-470b-b6be-e9d162de243e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a95b69ae-159e-425e-8f04-86fc50ee9e4b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7507750c-c339-4ee2-97cc-2452bcad7407
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ae5ce818-86fa-4a85-b06d-84923bb86d89
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a7623d84-7df3-49f2-8369-50fc365dba85
88fef395-7c9e-48d3-a8a3-681ad4a0e528	574ab7b1-8694-477c-bc7b-11e2818671e0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	77035cca-de49-4630-861c-c800d09839b6
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b267c094-4003-400a-ae96-b121a91c7e1e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	39fed7a5-1e3f-412d-a6cf-cf9f8144a9ae
88fef395-7c9e-48d3-a8a3-681ad4a0e528	87ace18a-5542-4528-b809-cfbfbe0bd518
88fef395-7c9e-48d3-a8a3-681ad4a0e528	16d13c92-706e-450e-b2ef-1c69a75b34fa
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6b07a29f-8b42-4ab0-a6c4-ba53daf2cf87
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1c74c6aa-a718-4f57-bfea-bbb40ce67981
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2bbf85c6-454c-470a-ba37-ba82bc8210ce
88fef395-7c9e-48d3-a8a3-681ad4a0e528	801abc36-fd80-4419-ab4c-d25b5de31092
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0dc1d428-3550-4855-9dee-7c3ca52ed1fd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e90991ca-e03d-4567-b0f7-9c0f8fd862a4
88fef395-7c9e-48d3-a8a3-681ad4a0e528	eb8a572c-0403-444c-bf44-6af9422125f9
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b9b4ffb4-0f7c-4c1e-aa6a-476903e353b4
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1d5cdeb5-1608-4ce8-8d80-b6480c7a9784
88fef395-7c9e-48d3-a8a3-681ad4a0e528	61f5c3c2-87cc-4fa1-b7b2-2599c0002128
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c13154d3-1b36-491c-8b1d-c927a5005f90
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6f77f77b-2cf1-468a-bfc1-5a532262a994
88fef395-7c9e-48d3-a8a3-681ad4a0e528	03f0773d-3067-40fe-8db8-b679ee4aed7f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6faf8e2a-7c87-4a39-90d0-6b8bc4df2062
88fef395-7c9e-48d3-a8a3-681ad4a0e528	fae77095-1840-4f7a-a755-9e4c9f841f4d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1e02f1eb-0289-4919-966c-6660538994e1
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f025fe8f-ef2c-413e-9c75-7819fffe5db5
88fef395-7c9e-48d3-a8a3-681ad4a0e528	299ed971-550f-4480-9751-b1488d2cb2e3
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d0655fed-7390-4716-a43f-25f25128008a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ed519d84-8901-4f10-9a4c-aa809de16ce2
3683891d-7774-4da8-a911-d99cca54b563	ed519d84-8901-4f10-9a4c-aa809de16ce2
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0a19916b-0a2e-4a5b-8f70-6bde1509603c
3683891d-7774-4da8-a911-d99cca54b563	0a19916b-0a2e-4a5b-8f70-6bde1509603c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c6496372-b265-4d49-b19d-693979a17490
3683891d-7774-4da8-a911-d99cca54b563	c6496372-b265-4d49-b19d-693979a17490
88fef395-7c9e-48d3-a8a3-681ad4a0e528	be16bfd5-9d03-476e-80b8-55e4f1a612ae
3683891d-7774-4da8-a911-d99cca54b563	be16bfd5-9d03-476e-80b8-55e4f1a612ae
88fef395-7c9e-48d3-a8a3-681ad4a0e528	8c4a6365-28c6-4190-a323-e477a647c6dd
3683891d-7774-4da8-a911-d99cca54b563	8c4a6365-28c6-4190-a323-e477a647c6dd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	13cbc155-d3fa-417e-b5fa-7937f80e63ab
3683891d-7774-4da8-a911-d99cca54b563	13cbc155-d3fa-417e-b5fa-7937f80e63ab
88fef395-7c9e-48d3-a8a3-681ad4a0e528	04c9787a-7501-449b-b951-8a7d18ba0378
3683891d-7774-4da8-a911-d99cca54b563	04c9787a-7501-449b-b951-8a7d18ba0378
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b7dcc95c-f5a9-4d53-893b-121a5bcb4189
3683891d-7774-4da8-a911-d99cca54b563	b7dcc95c-f5a9-4d53-893b-121a5bcb4189
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1165a967-b674-49cc-a9a7-c1e01314c40d
3683891d-7774-4da8-a911-d99cca54b563	1165a967-b674-49cc-a9a7-c1e01314c40d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4e718802-b2e2-4b90-b731-e039a83f8437
3683891d-7774-4da8-a911-d99cca54b563	4e718802-b2e2-4b90-b731-e039a83f8437
88fef395-7c9e-48d3-a8a3-681ad4a0e528	540d7f21-bb2f-4ec2-8ff3-93d7ddb2cafc
3683891d-7774-4da8-a911-d99cca54b563	540d7f21-bb2f-4ec2-8ff3-93d7ddb2cafc
88fef395-7c9e-48d3-a8a3-681ad4a0e528	12a8d917-2267-4d89-9100-b1d13d97c721
3683891d-7774-4da8-a911-d99cca54b563	12a8d917-2267-4d89-9100-b1d13d97c721
88fef395-7c9e-48d3-a8a3-681ad4a0e528	bde84374-d4de-446e-b970-19e86ea96cbd
3683891d-7774-4da8-a911-d99cca54b563	bde84374-d4de-446e-b970-19e86ea96cbd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	34cd9607-aca8-4703-a79d-9883cf9fbd58
3683891d-7774-4da8-a911-d99cca54b563	34cd9607-aca8-4703-a79d-9883cf9fbd58
88fef395-7c9e-48d3-a8a3-681ad4a0e528	bd1a4870-caca-4526-b861-f3eaf6130972
3683891d-7774-4da8-a911-d99cca54b563	bd1a4870-caca-4526-b861-f3eaf6130972
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4aa64e72-e6b7-46bc-bf06-ffc40d1215e8
3683891d-7774-4da8-a911-d99cca54b563	4aa64e72-e6b7-46bc-bf06-ffc40d1215e8
88fef395-7c9e-48d3-a8a3-681ad4a0e528	dd9a295d-0589-4510-9517-cbdf8b70dc89
3683891d-7774-4da8-a911-d99cca54b563	dd9a295d-0589-4510-9517-cbdf8b70dc89
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d2668617-7bb0-4dd6-b506-83d7caa19896
3683891d-7774-4da8-a911-d99cca54b563	d2668617-7bb0-4dd6-b506-83d7caa19896
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7afcf031-b197-4aa0-9029-fd713dd7e05b
3683891d-7774-4da8-a911-d99cca54b563	7afcf031-b197-4aa0-9029-fd713dd7e05b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0e024346-3ae4-4a16-b23f-ea9f3508b837
3683891d-7774-4da8-a911-d99cca54b563	0e024346-3ae4-4a16-b23f-ea9f3508b837
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6c3b8019-4446-45c4-b0a6-0b8ce2e2a1f6
3683891d-7774-4da8-a911-d99cca54b563	6c3b8019-4446-45c4-b0a6-0b8ce2e2a1f6
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f5bfd36b-1707-4e3c-8dd5-2439295683f3
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0239c8de-541f-47d0-ab1b-502fd2b5f3cf
3683891d-7774-4da8-a911-d99cca54b563	0239c8de-541f-47d0-ab1b-502fd2b5f3cf
88fef395-7c9e-48d3-a8a3-681ad4a0e528	48993220-8a3c-4cb7-91e4-14147a173997
3683891d-7774-4da8-a911-d99cca54b563	48993220-8a3c-4cb7-91e4-14147a173997
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d4f6560a-2d4a-4498-ae6d-98f7694fd528
3683891d-7774-4da8-a911-d99cca54b563	d4f6560a-2d4a-4498-ae6d-98f7694fd528
88fef395-7c9e-48d3-a8a3-681ad4a0e528	497a55fe-a046-4392-9fca-d8a379e8e88c
3683891d-7774-4da8-a911-d99cca54b563	497a55fe-a046-4392-9fca-d8a379e8e88c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1dd1a748-4ec2-42ee-a167-cc4383407de6
3683891d-7774-4da8-a911-d99cca54b563	1dd1a748-4ec2-42ee-a167-cc4383407de6
88fef395-7c9e-48d3-a8a3-681ad4a0e528	9e7cf311-9a9f-4c21-a152-4f69b8037d90
3683891d-7774-4da8-a911-d99cca54b563	9e7cf311-9a9f-4c21-a152-4f69b8037d90
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4644d184-b6f2-4b66-b27f-42474c090026
3683891d-7774-4da8-a911-d99cca54b563	4644d184-b6f2-4b66-b27f-42474c090026
88fef395-7c9e-48d3-a8a3-681ad4a0e528	dddc8a2f-aecd-462d-adc6-dec294a89509
3683891d-7774-4da8-a911-d99cca54b563	dddc8a2f-aecd-462d-adc6-dec294a89509
88fef395-7c9e-48d3-a8a3-681ad4a0e528	feeefe6b-97a4-4579-9a21-f19f53b2e5e2
3683891d-7774-4da8-a911-d99cca54b563	feeefe6b-97a4-4579-9a21-f19f53b2e5e2
88fef395-7c9e-48d3-a8a3-681ad4a0e528	20c947ac-906a-46e8-a8b0-4f3e85241eb7
3683891d-7774-4da8-a911-d99cca54b563	20c947ac-906a-46e8-a8b0-4f3e85241eb7
88fef395-7c9e-48d3-a8a3-681ad4a0e528	aed7b841-2a73-41ae-952d-7e15a626999c
3683891d-7774-4da8-a911-d99cca54b563	aed7b841-2a73-41ae-952d-7e15a626999c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1141c2dc-e745-4bc5-b5e2-bd469dc51b2d
3683891d-7774-4da8-a911-d99cca54b563	1141c2dc-e745-4bc5-b5e2-bd469dc51b2d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c4e1e821-2d64-463c-b8b9-d0959a229651
3683891d-7774-4da8-a911-d99cca54b563	c4e1e821-2d64-463c-b8b9-d0959a229651
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7a6eedbe-0fe8-4201-9b80-74cf847a0ad0
3683891d-7774-4da8-a911-d99cca54b563	7a6eedbe-0fe8-4201-9b80-74cf847a0ad0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3a9cd1ee-590e-439e-9424-46a81e673704
3683891d-7774-4da8-a911-d99cca54b563	3a9cd1ee-590e-439e-9424-46a81e673704
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4d765f5a-eefa-4ec8-82e0-9678f8183078
3683891d-7774-4da8-a911-d99cca54b563	4d765f5a-eefa-4ec8-82e0-9678f8183078
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f90b39f4-2613-473a-ab0f-ea2bf779ec2b
3683891d-7774-4da8-a911-d99cca54b563	f90b39f4-2613-473a-ab0f-ea2bf779ec2b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d42a835c-5858-44fd-ae58-149729c8efbb
3683891d-7774-4da8-a911-d99cca54b563	d42a835c-5858-44fd-ae58-149729c8efbb
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3c428d4f-6344-41e4-ab49-ad4a7b9995b0
3683891d-7774-4da8-a911-d99cca54b563	3c428d4f-6344-41e4-ab49-ad4a7b9995b0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f13461b8-d52e-4c03-ad0f-6f01bcaeceb4
3683891d-7774-4da8-a911-d99cca54b563	f13461b8-d52e-4c03-ad0f-6f01bcaeceb4
88fef395-7c9e-48d3-a8a3-681ad4a0e528	31bac17e-efd0-46eb-a938-5f7abae2a065
3683891d-7774-4da8-a911-d99cca54b563	31bac17e-efd0-46eb-a938-5f7abae2a065
88fef395-7c9e-48d3-a8a3-681ad4a0e528	69e5a53a-7ef1-4d65-b1a6-892ec5869a18
3683891d-7774-4da8-a911-d99cca54b563	69e5a53a-7ef1-4d65-b1a6-892ec5869a18
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a8b73ea3-7240-4c05-8e9c-0f907eeb6d23
3683891d-7774-4da8-a911-d99cca54b563	a8b73ea3-7240-4c05-8e9c-0f907eeb6d23
88fef395-7c9e-48d3-a8a3-681ad4a0e528	455c6a45-0f53-4fa5-aa63-47acd213a9c2
3683891d-7774-4da8-a911-d99cca54b563	455c6a45-0f53-4fa5-aa63-47acd213a9c2
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4cdc92a1-b658-40ab-81b0-d32f7e7f0a2a
3683891d-7774-4da8-a911-d99cca54b563	4cdc92a1-b658-40ab-81b0-d32f7e7f0a2a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c82d9047-1077-4d78-bbd1-591503363f4f
3683891d-7774-4da8-a911-d99cca54b563	c82d9047-1077-4d78-bbd1-591503363f4f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2d48095e-35d6-44cf-a6fa-0d8cf51c1255
3683891d-7774-4da8-a911-d99cca54b563	2d48095e-35d6-44cf-a6fa-0d8cf51c1255
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a3d83366-9b09-46e3-9662-524834307cbd
3683891d-7774-4da8-a911-d99cca54b563	a3d83366-9b09-46e3-9662-524834307cbd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f6de0163-9bc5-406b-bd6f-db8f1180fe1e
3683891d-7774-4da8-a911-d99cca54b563	f6de0163-9bc5-406b-bd6f-db8f1180fe1e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	57c658c7-369c-4003-928b-ba26b3efbb52
3683891d-7774-4da8-a911-d99cca54b563	57c658c7-369c-4003-928b-ba26b3efbb52
88fef395-7c9e-48d3-a8a3-681ad4a0e528	149b8cdf-47eb-4fa6-96b5-45a3871d5822
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f44533bc-9409-4931-b988-ef218d9c6d3a
3683891d-7774-4da8-a911-d99cca54b563	f44533bc-9409-4931-b988-ef218d9c6d3a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	18d6be91-6f9a-4c7b-9563-10b9db7bbd6a
3683891d-7774-4da8-a911-d99cca54b563	18d6be91-6f9a-4c7b-9563-10b9db7bbd6a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0a60325a-8701-4904-b209-203276fe8be0
3683891d-7774-4da8-a911-d99cca54b563	0a60325a-8701-4904-b209-203276fe8be0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	931d3625-b3ef-42cf-837c-2d6537fb0c1e
3683891d-7774-4da8-a911-d99cca54b563	931d3625-b3ef-42cf-837c-2d6537fb0c1e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	82aec193-ab52-4e78-9317-52f5541d2310
3683891d-7774-4da8-a911-d99cca54b563	82aec193-ab52-4e78-9317-52f5541d2310
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ab29de77-d9fc-485b-a5ad-1183cf01fe52
3683891d-7774-4da8-a911-d99cca54b563	ab29de77-d9fc-485b-a5ad-1183cf01fe52
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2104a682-2d2f-47e8-b310-28b08922930d
3683891d-7774-4da8-a911-d99cca54b563	2104a682-2d2f-47e8-b310-28b08922930d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7d49340d-d119-4283-81a7-dac2de05854c
3683891d-7774-4da8-a911-d99cca54b563	7d49340d-d119-4283-81a7-dac2de05854c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	447a7390-eaf8-481d-81de-955ee9144ecd
3683891d-7774-4da8-a911-d99cca54b563	447a7390-eaf8-481d-81de-955ee9144ecd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c341c79f-4ecb-4c6a-bd8d-6f81ddd5dced
3683891d-7774-4da8-a911-d99cca54b563	c341c79f-4ecb-4c6a-bd8d-6f81ddd5dced
88fef395-7c9e-48d3-a8a3-681ad4a0e528	52fb9ed3-bb0e-4c78-96c5-8a32a4ec119e
3683891d-7774-4da8-a911-d99cca54b563	52fb9ed3-bb0e-4c78-96c5-8a32a4ec119e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	335e854d-1381-4cab-96b0-73685bda419d
3683891d-7774-4da8-a911-d99cca54b563	335e854d-1381-4cab-96b0-73685bda419d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f37fa9d7-b835-4000-b086-8658ffcde138
3683891d-7774-4da8-a911-d99cca54b563	f37fa9d7-b835-4000-b086-8658ffcde138
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1b61351c-f377-4b1b-9e5b-8419c038850e
3683891d-7774-4da8-a911-d99cca54b563	1b61351c-f377-4b1b-9e5b-8419c038850e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c02f06f8-4295-4c01-9b40-871754664925
3683891d-7774-4da8-a911-d99cca54b563	c02f06f8-4295-4c01-9b40-871754664925
88fef395-7c9e-48d3-a8a3-681ad4a0e528	96c11dfe-adba-48b2-ba12-4e9e5c6fe02e
3683891d-7774-4da8-a911-d99cca54b563	96c11dfe-adba-48b2-ba12-4e9e5c6fe02e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	414526e0-45f4-4177-9bb3-cf7ce5d2e0cb
3683891d-7774-4da8-a911-d99cca54b563	414526e0-45f4-4177-9bb3-cf7ce5d2e0cb
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ac0f7b28-ab11-4b1c-a8d5-315f8dcd4ece
3683891d-7774-4da8-a911-d99cca54b563	ac0f7b28-ab11-4b1c-a8d5-315f8dcd4ece
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3846695e-c027-4da0-8b1d-a6b191184bdb
3683891d-7774-4da8-a911-d99cca54b563	3846695e-c027-4da0-8b1d-a6b191184bdb
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b16322c8-a93f-4d1c-977d-9d99f79530b7
3683891d-7774-4da8-a911-d99cca54b563	b16322c8-a93f-4d1c-977d-9d99f79530b7
88fef395-7c9e-48d3-a8a3-681ad4a0e528	9d4f707e-947e-4b49-a5f2-2595389909af
3683891d-7774-4da8-a911-d99cca54b563	9d4f707e-947e-4b49-a5f2-2595389909af
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6ee96fb9-7f48-4605-9463-993c0cd4ae42
3683891d-7774-4da8-a911-d99cca54b563	6ee96fb9-7f48-4605-9463-993c0cd4ae42
88fef395-7c9e-48d3-a8a3-681ad4a0e528	51c02415-a250-4879-a173-231d147ff0ad
3683891d-7774-4da8-a911-d99cca54b563	51c02415-a250-4879-a173-231d147ff0ad
88fef395-7c9e-48d3-a8a3-681ad4a0e528	01e92f19-2a1a-4a00-8034-7afe2bc8d8b7
3683891d-7774-4da8-a911-d99cca54b563	01e92f19-2a1a-4a00-8034-7afe2bc8d8b7
88fef395-7c9e-48d3-a8a3-681ad4a0e528	690d0185-7e16-4f50-8b68-925c2f07a851
3683891d-7774-4da8-a911-d99cca54b563	690d0185-7e16-4f50-8b68-925c2f07a851
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ebfe7e97-dbd0-4281-9a9a-3934124d2662
3683891d-7774-4da8-a911-d99cca54b563	ebfe7e97-dbd0-4281-9a9a-3934124d2662
88fef395-7c9e-48d3-a8a3-681ad4a0e528	28352195-bb82-4ff0-b984-81823c3502b3
3683891d-7774-4da8-a911-d99cca54b563	28352195-bb82-4ff0-b984-81823c3502b3
88fef395-7c9e-48d3-a8a3-681ad4a0e528	67362403-f2e9-4a7e-8646-a468e8f3a877
3683891d-7774-4da8-a911-d99cca54b563	67362403-f2e9-4a7e-8646-a468e8f3a877
88fef395-7c9e-48d3-a8a3-681ad4a0e528	de0e874e-db86-406a-b8f2-2fe2f76e0007
3683891d-7774-4da8-a911-d99cca54b563	de0e874e-db86-406a-b8f2-2fe2f76e0007
88fef395-7c9e-48d3-a8a3-681ad4a0e528	9323b46c-2262-446a-98f6-59202944077e
3683891d-7774-4da8-a911-d99cca54b563	9323b46c-2262-446a-98f6-59202944077e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e3ee8ec0-3344-42f6-bd7c-02bac7f0d6c9
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2fc4e85e-9b20-4387-a168-70eb9f439807
3683891d-7774-4da8-a911-d99cca54b563	2fc4e85e-9b20-4387-a168-70eb9f439807
88fef395-7c9e-48d3-a8a3-681ad4a0e528	155c7f59-e040-4bc4-a6bf-6df9fe6c2b38
3683891d-7774-4da8-a911-d99cca54b563	155c7f59-e040-4bc4-a6bf-6df9fe6c2b38
88fef395-7c9e-48d3-a8a3-681ad4a0e528	9b5c865a-b5ab-4bbe-a0f7-82b9c7826ec4
3683891d-7774-4da8-a911-d99cca54b563	9b5c865a-b5ab-4bbe-a0f7-82b9c7826ec4
88fef395-7c9e-48d3-a8a3-681ad4a0e528	896052cb-5a1d-4fd8-9145-f437f5e64d3e
3683891d-7774-4da8-a911-d99cca54b563	896052cb-5a1d-4fd8-9145-f437f5e64d3e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	96950433-db39-4198-ac5e-3053c2081cc7
3683891d-7774-4da8-a911-d99cca54b563	96950433-db39-4198-ac5e-3053c2081cc7
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1a7196cf-9d87-4430-9d20-d4f6104f14cd
3683891d-7774-4da8-a911-d99cca54b563	1a7196cf-9d87-4430-9d20-d4f6104f14cd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	5b640714-92c8-4deb-b56e-37d51829dabb
3683891d-7774-4da8-a911-d99cca54b563	5b640714-92c8-4deb-b56e-37d51829dabb
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c04aacd2-96c2-4e95-bacc-88b2e07c6ef6
3683891d-7774-4da8-a911-d99cca54b563	c04aacd2-96c2-4e95-bacc-88b2e07c6ef6
88fef395-7c9e-48d3-a8a3-681ad4a0e528	25db594d-94dd-4332-8ab1-197f0cc4d447
3683891d-7774-4da8-a911-d99cca54b563	25db594d-94dd-4332-8ab1-197f0cc4d447
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0f58cf8d-b0db-4024-985e-5c8c8e413c93
3683891d-7774-4da8-a911-d99cca54b563	0f58cf8d-b0db-4024-985e-5c8c8e413c93
88fef395-7c9e-48d3-a8a3-681ad4a0e528	8fff6073-8e89-4ab8-98eb-c29138e03827
3683891d-7774-4da8-a911-d99cca54b563	8fff6073-8e89-4ab8-98eb-c29138e03827
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f3db6130-bf80-4b72-8d6d-bca6717a0b75
3683891d-7774-4da8-a911-d99cca54b563	f3db6130-bf80-4b72-8d6d-bca6717a0b75
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3a4e720d-7fc6-4dbc-8a39-ea61fe2f7d75
3683891d-7774-4da8-a911-d99cca54b563	3a4e720d-7fc6-4dbc-8a39-ea61fe2f7d75
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ea6918ce-441a-4542-8bfe-39cf13037a9f
3683891d-7774-4da8-a911-d99cca54b563	ea6918ce-441a-4542-8bfe-39cf13037a9f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e2388f5e-1337-49ec-9a93-4f7d3de8867b
3683891d-7774-4da8-a911-d99cca54b563	e2388f5e-1337-49ec-9a93-4f7d3de8867b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3bca7fd0-6d77-46cb-a06d-3e87139737b5
3683891d-7774-4da8-a911-d99cca54b563	3bca7fd0-6d77-46cb-a06d-3e87139737b5
88fef395-7c9e-48d3-a8a3-681ad4a0e528	579fdde8-fe6c-4aa3-b53f-a232e6f8c56a
3683891d-7774-4da8-a911-d99cca54b563	579fdde8-fe6c-4aa3-b53f-a232e6f8c56a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c9faa91d-918a-4bf2-926d-cf9da3944cce
3683891d-7774-4da8-a911-d99cca54b563	c9faa91d-918a-4bf2-926d-cf9da3944cce
88fef395-7c9e-48d3-a8a3-681ad4a0e528	9ae6ed4e-41d2-4d1c-9c46-14880ce1d475
3683891d-7774-4da8-a911-d99cca54b563	9ae6ed4e-41d2-4d1c-9c46-14880ce1d475
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3fa78778-bdfc-4129-9da9-425711b5c13b
3683891d-7774-4da8-a911-d99cca54b563	3fa78778-bdfc-4129-9da9-425711b5c13b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	93538e01-9cea-466c-ad06-f3388fbb71cc
3683891d-7774-4da8-a911-d99cca54b563	93538e01-9cea-466c-ad06-f3388fbb71cc
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c0871208-144b-4d8a-9a78-e905f34648fd
3683891d-7774-4da8-a911-d99cca54b563	c0871208-144b-4d8a-9a78-e905f34648fd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e0429b99-cbc9-4e8e-9812-3295652c1aa9
3683891d-7774-4da8-a911-d99cca54b563	e0429b99-cbc9-4e8e-9812-3295652c1aa9
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e123f5b2-e1d2-4a9e-ac74-039e0a7e5c18
3683891d-7774-4da8-a911-d99cca54b563	e123f5b2-e1d2-4a9e-ac74-039e0a7e5c18
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c31eaa69-c5f5-4fe3-91c8-cd4d2ad8d874
3683891d-7774-4da8-a911-d99cca54b563	c31eaa69-c5f5-4fe3-91c8-cd4d2ad8d874
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d0146e1f-06aa-4b55-ad37-c9270763bd70
3683891d-7774-4da8-a911-d99cca54b563	d0146e1f-06aa-4b55-ad37-c9270763bd70
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0aa5ae17-d804-451d-beef-db95d0212bb9
3683891d-7774-4da8-a911-d99cca54b563	0aa5ae17-d804-451d-beef-db95d0212bb9
88fef395-7c9e-48d3-a8a3-681ad4a0e528	81f334a9-6cc8-4377-92f9-560aedae8468
3683891d-7774-4da8-a911-d99cca54b563	81f334a9-6cc8-4377-92f9-560aedae8468
88fef395-7c9e-48d3-a8a3-681ad4a0e528	acea5608-e353-4f9c-8cce-3dcbef376b42
3683891d-7774-4da8-a911-d99cca54b563	acea5608-e353-4f9c-8cce-3dcbef376b42
88fef395-7c9e-48d3-a8a3-681ad4a0e528	335921d5-8970-479f-9015-e01de9b5d408
3683891d-7774-4da8-a911-d99cca54b563	335921d5-8970-479f-9015-e01de9b5d408
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c65be18e-0e57-4709-a4c6-0cb1ac2f2985
88fef395-7c9e-48d3-a8a3-681ad4a0e528	84b5c071-e4af-4f2b-8848-63a4b85f3015
3683891d-7774-4da8-a911-d99cca54b563	84b5c071-e4af-4f2b-8848-63a4b85f3015
88fef395-7c9e-48d3-a8a3-681ad4a0e528	85fceec6-294f-417c-8fee-d210318982bf
3683891d-7774-4da8-a911-d99cca54b563	85fceec6-294f-417c-8fee-d210318982bf
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ab8731f7-383f-4ef9-8582-a01edb2b4473
3683891d-7774-4da8-a911-d99cca54b563	ab8731f7-383f-4ef9-8582-a01edb2b4473
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4f507cb0-b354-41b0-ad6d-635e3c97d632
3683891d-7774-4da8-a911-d99cca54b563	4f507cb0-b354-41b0-ad6d-635e3c97d632
88fef395-7c9e-48d3-a8a3-681ad4a0e528	38ce54ab-f596-430e-b91e-845ab885a8f5
3683891d-7774-4da8-a911-d99cca54b563	38ce54ab-f596-430e-b91e-845ab885a8f5
88fef395-7c9e-48d3-a8a3-681ad4a0e528	859d63df-1df4-49a2-aac2-3031b24162b6
3683891d-7774-4da8-a911-d99cca54b563	859d63df-1df4-49a2-aac2-3031b24162b6
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e97ca1b3-b176-4211-86e6-092ec4e47b18
3683891d-7774-4da8-a911-d99cca54b563	e97ca1b3-b176-4211-86e6-092ec4e47b18
88fef395-7c9e-48d3-a8a3-681ad4a0e528	cd5dd77f-5582-44d3-a69d-7022ef122678
3683891d-7774-4da8-a911-d99cca54b563	cd5dd77f-5582-44d3-a69d-7022ef122678
88fef395-7c9e-48d3-a8a3-681ad4a0e528	eeebf39a-8306-40fa-9f67-00c43bc35fad
3683891d-7774-4da8-a911-d99cca54b563	eeebf39a-8306-40fa-9f67-00c43bc35fad
dee400c3-0b5f-4e48-869d-32f42ffe3096	eb25dc25-4c42-471c-808e-958cfb950207
dee400c3-0b5f-4e48-869d-32f42ffe3096	ed9a90cc-4275-42cd-ad58-7c2da467e8b7
dee400c3-0b5f-4e48-869d-32f42ffe3096	6d903392-5c17-4938-90f0-dd09c26dce56
dee400c3-0b5f-4e48-869d-32f42ffe3096	2c796032-a738-4d13-a77b-ba869aa7a506
dee400c3-0b5f-4e48-869d-32f42ffe3096	18289685-62c3-499e-9b34-b299a1157390
dee400c3-0b5f-4e48-869d-32f42ffe3096	ce5bc54f-dcde-4196-a524-b22ed68a46e9
dee400c3-0b5f-4e48-869d-32f42ffe3096	06c4ab52-bbf4-42d3-b16f-c9078621d29b
dee400c3-0b5f-4e48-869d-32f42ffe3096	1848d29e-76d9-40ca-90dc-b501361de726
dee400c3-0b5f-4e48-869d-32f42ffe3096	ed25f349-b288-4f80-b331-88f5d085b8da
dee400c3-0b5f-4e48-869d-32f42ffe3096	cdbf6b4c-fc01-47b3-8837-41ce5ba063e7
dee400c3-0b5f-4e48-869d-32f42ffe3096	d9985ab2-10c4-4342-a159-ef7ec07c0cc9
dee400c3-0b5f-4e48-869d-32f42ffe3096	f126ba99-3bb5-4929-9b2d-0e982a105297
dee400c3-0b5f-4e48-869d-32f42ffe3096	04bac37d-e47b-4795-ad5a-ec975f87cbd2
dee400c3-0b5f-4e48-869d-32f42ffe3096	e3a17f96-3484-4fda-b3a0-e816b78c7dc4
dee400c3-0b5f-4e48-869d-32f42ffe3096	7a27dc03-2755-4c81-a208-2a8077f00ad3
dee400c3-0b5f-4e48-869d-32f42ffe3096	3274da6b-16c0-455b-9233-40b3a116d8aa
dee400c3-0b5f-4e48-869d-32f42ffe3096	faaad6a5-d26f-432b-8605-a9092d8c3252
dee400c3-0b5f-4e48-869d-32f42ffe3096	2caeefa7-a619-4a93-ab32-cf17fb8bf960
dee400c3-0b5f-4e48-869d-32f42ffe3096	f87bfe06-5b40-4b2e-b1de-1a69a7ec54e1
dee400c3-0b5f-4e48-869d-32f42ffe3096	0248f756-71a3-49ed-9f5c-a437d8a72231
dee400c3-0b5f-4e48-869d-32f42ffe3096	09c0bd8c-da86-4980-84c4-831f5faae479
dee400c3-0b5f-4e48-869d-32f42ffe3096	6969e4ae-dc18-4af0-a950-3c66fd99587c
dee400c3-0b5f-4e48-869d-32f42ffe3096	99f6aa99-e5b1-4459-859b-1464a6d4b339
dee400c3-0b5f-4e48-869d-32f42ffe3096	e96bf5be-1cd2-4724-9d77-059379b2c85d
dee400c3-0b5f-4e48-869d-32f42ffe3096	c5a91ac5-b09e-4629-902c-add64e2281b1
dee400c3-0b5f-4e48-869d-32f42ffe3096	b3bf6fd1-dc43-480c-823c-2516b077c36b
dee400c3-0b5f-4e48-869d-32f42ffe3096	aca1e5e1-daf4-4d30-b0da-cb89dbc0b4ec
dee400c3-0b5f-4e48-869d-32f42ffe3096	91dbac8b-2882-4606-b691-e58551c49789
dee400c3-0b5f-4e48-869d-32f42ffe3096	32368a0a-ed56-4597-a9da-531d7f494930
dee400c3-0b5f-4e48-869d-32f42ffe3096	b64a0d55-e254-4afd-8d60-5232a78a688a
dee400c3-0b5f-4e48-869d-32f42ffe3096	37a4f75e-7140-4afa-a9fb-ecc5a11fb424
dee400c3-0b5f-4e48-869d-32f42ffe3096	25601515-c472-4e2c-8c0e-f964d9165e61
dee400c3-0b5f-4e48-869d-32f42ffe3096	c46716a2-5886-45f9-9ca7-c4642232c82d
dee400c3-0b5f-4e48-869d-32f42ffe3096	8f84152e-8180-4e7c-9087-151696fe32a1
dee400c3-0b5f-4e48-869d-32f42ffe3096	588b9435-65a9-4a92-a6ab-c87d7149f45e
dee400c3-0b5f-4e48-869d-32f42ffe3096	9496adc8-822f-4345-af3b-86c544573708
dee400c3-0b5f-4e48-869d-32f42ffe3096	dd14713f-eaaa-40f1-8bc2-4321dcac5f49
dee400c3-0b5f-4e48-869d-32f42ffe3096	39067532-7d20-4939-a6be-466a7544e373
dee400c3-0b5f-4e48-869d-32f42ffe3096	5fd38f0d-ba29-4ba1-b8d8-4862634548fa
dee400c3-0b5f-4e48-869d-32f42ffe3096	5744912d-87d1-4835-aeeb-ddeb8994791b
dee400c3-0b5f-4e48-869d-32f42ffe3096	c68aa999-f49b-4849-bb36-f27de0414f05
dee400c3-0b5f-4e48-869d-32f42ffe3096	604ee057-b13f-49a3-89bf-3fe40b25b27c
dee400c3-0b5f-4e48-869d-32f42ffe3096	ed519d84-8901-4f10-9a4c-aa809de16ce2
dee400c3-0b5f-4e48-869d-32f42ffe3096	0a19916b-0a2e-4a5b-8f70-6bde1509603c
dee400c3-0b5f-4e48-869d-32f42ffe3096	be16bfd5-9d03-476e-80b8-55e4f1a612ae
dee400c3-0b5f-4e48-869d-32f42ffe3096	8c4a6365-28c6-4190-a323-e477a647c6dd
dee400c3-0b5f-4e48-869d-32f42ffe3096	13cbc155-d3fa-417e-b5fa-7937f80e63ab
dee400c3-0b5f-4e48-869d-32f42ffe3096	04c9787a-7501-449b-b951-8a7d18ba0378
dee400c3-0b5f-4e48-869d-32f42ffe3096	b7dcc95c-f5a9-4d53-893b-121a5bcb4189
dee400c3-0b5f-4e48-869d-32f42ffe3096	1165a967-b674-49cc-a9a7-c1e01314c40d
dee400c3-0b5f-4e48-869d-32f42ffe3096	4e718802-b2e2-4b90-b731-e039a83f8437
dee400c3-0b5f-4e48-869d-32f42ffe3096	12a8d917-2267-4d89-9100-b1d13d97c721
dee400c3-0b5f-4e48-869d-32f42ffe3096	bde84374-d4de-446e-b970-19e86ea96cbd
dee400c3-0b5f-4e48-869d-32f42ffe3096	dd9a295d-0589-4510-9517-cbdf8b70dc89
dee400c3-0b5f-4e48-869d-32f42ffe3096	d2668617-7bb0-4dd6-b506-83d7caa19896
dee400c3-0b5f-4e48-869d-32f42ffe3096	7afcf031-b197-4aa0-9029-fd713dd7e05b
dee400c3-0b5f-4e48-869d-32f42ffe3096	0e024346-3ae4-4a16-b23f-ea9f3508b837
dee400c3-0b5f-4e48-869d-32f42ffe3096	6c3b8019-4446-45c4-b0a6-0b8ce2e2a1f6
dee400c3-0b5f-4e48-869d-32f42ffe3096	f5bfd36b-1707-4e3c-8dd5-2439295683f3
dee400c3-0b5f-4e48-869d-32f42ffe3096	0239c8de-541f-47d0-ab1b-502fd2b5f3cf
dee400c3-0b5f-4e48-869d-32f42ffe3096	48993220-8a3c-4cb7-91e4-14147a173997
dee400c3-0b5f-4e48-869d-32f42ffe3096	d4f6560a-2d4a-4498-ae6d-98f7694fd528
dee400c3-0b5f-4e48-869d-32f42ffe3096	497a55fe-a046-4392-9fca-d8a379e8e88c
dee400c3-0b5f-4e48-869d-32f42ffe3096	1dd1a748-4ec2-42ee-a167-cc4383407de6
dee400c3-0b5f-4e48-869d-32f42ffe3096	20c947ac-906a-46e8-a8b0-4f3e85241eb7
dee400c3-0b5f-4e48-869d-32f42ffe3096	aed7b841-2a73-41ae-952d-7e15a626999c
dee400c3-0b5f-4e48-869d-32f42ffe3096	c4e1e821-2d64-463c-b8b9-d0959a229651
dee400c3-0b5f-4e48-869d-32f42ffe3096	7a6eedbe-0fe8-4201-9b80-74cf847a0ad0
dee400c3-0b5f-4e48-869d-32f42ffe3096	3a9cd1ee-590e-439e-9424-46a81e673704
dee400c3-0b5f-4e48-869d-32f42ffe3096	4d765f5a-eefa-4ec8-82e0-9678f8183078
dee400c3-0b5f-4e48-869d-32f42ffe3096	f90b39f4-2613-473a-ab0f-ea2bf779ec2b
dee400c3-0b5f-4e48-869d-32f42ffe3096	d42a835c-5858-44fd-ae58-149729c8efbb
dee400c3-0b5f-4e48-869d-32f42ffe3096	3c428d4f-6344-41e4-ab49-ad4a7b9995b0
dee400c3-0b5f-4e48-869d-32f42ffe3096	31bac17e-efd0-46eb-a938-5f7abae2a065
dee400c3-0b5f-4e48-869d-32f42ffe3096	69e5a53a-7ef1-4d65-b1a6-892ec5869a18
dee400c3-0b5f-4e48-869d-32f42ffe3096	c82d9047-1077-4d78-bbd1-591503363f4f
dee400c3-0b5f-4e48-869d-32f42ffe3096	2d48095e-35d6-44cf-a6fa-0d8cf51c1255
dee400c3-0b5f-4e48-869d-32f42ffe3096	a3d83366-9b09-46e3-9662-524834307cbd
dee400c3-0b5f-4e48-869d-32f42ffe3096	f6de0163-9bc5-406b-bd6f-db8f1180fe1e
dee400c3-0b5f-4e48-869d-32f42ffe3096	57c658c7-369c-4003-928b-ba26b3efbb52
dee400c3-0b5f-4e48-869d-32f42ffe3096	149b8cdf-47eb-4fa6-96b5-45a3871d5822
dee400c3-0b5f-4e48-869d-32f42ffe3096	f44533bc-9409-4931-b988-ef218d9c6d3a
dee400c3-0b5f-4e48-869d-32f42ffe3096	18d6be91-6f9a-4c7b-9563-10b9db7bbd6a
dee400c3-0b5f-4e48-869d-32f42ffe3096	0a60325a-8701-4904-b209-203276fe8be0
dee400c3-0b5f-4e48-869d-32f42ffe3096	931d3625-b3ef-42cf-837c-2d6537fb0c1e
dee400c3-0b5f-4e48-869d-32f42ffe3096	82aec193-ab52-4e78-9317-52f5541d2310
dee400c3-0b5f-4e48-869d-32f42ffe3096	ac0f7b28-ab11-4b1c-a8d5-315f8dcd4ece
dee400c3-0b5f-4e48-869d-32f42ffe3096	3846695e-c027-4da0-8b1d-a6b191184bdb
dee400c3-0b5f-4e48-869d-32f42ffe3096	ebfe7e97-dbd0-4281-9a9a-3934124d2662
dee400c3-0b5f-4e48-869d-32f42ffe3096	28352195-bb82-4ff0-b984-81823c3502b3
dee400c3-0b5f-4e48-869d-32f42ffe3096	67362403-f2e9-4a7e-8646-a468e8f3a877
dee400c3-0b5f-4e48-869d-32f42ffe3096	de0e874e-db86-406a-b8f2-2fe2f76e0007
dee400c3-0b5f-4e48-869d-32f42ffe3096	9323b46c-2262-446a-98f6-59202944077e
dee400c3-0b5f-4e48-869d-32f42ffe3096	e3ee8ec0-3344-42f6-bd7c-02bac7f0d6c9
dee400c3-0b5f-4e48-869d-32f42ffe3096	155c7f59-e040-4bc4-a6bf-6df9fe6c2b38
dee400c3-0b5f-4e48-869d-32f42ffe3096	9b5c865a-b5ab-4bbe-a0f7-82b9c7826ec4
dee400c3-0b5f-4e48-869d-32f42ffe3096	c9faa91d-918a-4bf2-926d-cf9da3944cce
dee400c3-0b5f-4e48-869d-32f42ffe3096	9ae6ed4e-41d2-4d1c-9c46-14880ce1d475
dee400c3-0b5f-4e48-869d-32f42ffe3096	d0146e1f-06aa-4b55-ad37-c9270763bd70
dee400c3-0b5f-4e48-869d-32f42ffe3096	0aa5ae17-d804-451d-beef-db95d0212bb9
dee400c3-0b5f-4e48-869d-32f42ffe3096	81f334a9-6cc8-4377-92f9-560aedae8468
dee400c3-0b5f-4e48-869d-32f42ffe3096	acea5608-e353-4f9c-8cce-3dcbef376b42
dee400c3-0b5f-4e48-869d-32f42ffe3096	335921d5-8970-479f-9015-e01de9b5d408
dee400c3-0b5f-4e48-869d-32f42ffe3096	c65be18e-0e57-4709-a4c6-0cb1ac2f2985
dee400c3-0b5f-4e48-869d-32f42ffe3096	85fceec6-294f-417c-8fee-d210318982bf
dee400c3-0b5f-4e48-869d-32f42ffe3096	ab8731f7-383f-4ef9-8582-a01edb2b4473
d9f3439a-4c15-4059-af57-8339087035ea	2c796032-a738-4d13-a77b-ba869aa7a506
d9f3439a-4c15-4059-af57-8339087035ea	18289685-62c3-499e-9b34-b299a1157390
d9f3439a-4c15-4059-af57-8339087035ea	ce5bc54f-dcde-4196-a524-b22ed68a46e9
d9f3439a-4c15-4059-af57-8339087035ea	06c4ab52-bbf4-42d3-b16f-c9078621d29b
d9f3439a-4c15-4059-af57-8339087035ea	ed25f349-b288-4f80-b331-88f5d085b8da
d9f3439a-4c15-4059-af57-8339087035ea	b596a43e-1260-4575-b6e0-13362ab70321
d9f3439a-4c15-4059-af57-8339087035ea	ac2a0b3f-606b-4866-be8e-02a2e6577003
d9f3439a-4c15-4059-af57-8339087035ea	b0790ed4-525e-4a84-8f91-9a09e019cf19
d9f3439a-4c15-4059-af57-8339087035ea	5fea6920-8f98-4f4b-8626-1fdf37224dab
d9f3439a-4c15-4059-af57-8339087035ea	e96bf5be-1cd2-4724-9d77-059379b2c85d
d9f3439a-4c15-4059-af57-8339087035ea	77887b70-f418-4592-9496-832545531e9e
d9f3439a-4c15-4059-af57-8339087035ea	b399a1a9-7909-4e5d-9500-bc9e5a6cc060
d9f3439a-4c15-4059-af57-8339087035ea	7ce856e1-876d-4362-9f4a-e03845b3b10f
d9f3439a-4c15-4059-af57-8339087035ea	4e70e3cc-8ebc-4771-beab-e087c367bb98
d9f3439a-4c15-4059-af57-8339087035ea	8f84152e-8180-4e7c-9087-151696fe32a1
d9f3439a-4c15-4059-af57-8339087035ea	8c4a6365-28c6-4190-a323-e477a647c6dd
d9f3439a-4c15-4059-af57-8339087035ea	13cbc155-d3fa-417e-b5fa-7937f80e63ab
d9f3439a-4c15-4059-af57-8339087035ea	04c9787a-7501-449b-b951-8a7d18ba0378
d9f3439a-4c15-4059-af57-8339087035ea	b7dcc95c-f5a9-4d53-893b-121a5bcb4189
d9f3439a-4c15-4059-af57-8339087035ea	4e718802-b2e2-4b90-b731-e039a83f8437
d9f3439a-4c15-4059-af57-8339087035ea	7a6eedbe-0fe8-4201-9b80-74cf847a0ad0
d9f3439a-4c15-4059-af57-8339087035ea	3a9cd1ee-590e-439e-9424-46a81e673704
d9f3439a-4c15-4059-af57-8339087035ea	4d765f5a-eefa-4ec8-82e0-9678f8183078
d9f3439a-4c15-4059-af57-8339087035ea	f90b39f4-2613-473a-ab0f-ea2bf779ec2b
d9f3439a-4c15-4059-af57-8339087035ea	3c428d4f-6344-41e4-ab49-ad4a7b9995b0
d9f3439a-4c15-4059-af57-8339087035ea	1b61351c-f377-4b1b-9e5b-8419c038850e
d9f3439a-4c15-4059-af57-8339087035ea	c02f06f8-4295-4c01-9b40-871754664925
d9f3439a-4c15-4059-af57-8339087035ea	96c11dfe-adba-48b2-ba12-4e9e5c6fe02e
d9f3439a-4c15-4059-af57-8339087035ea	414526e0-45f4-4177-9bb3-cf7ce5d2e0cb
d9f3439a-4c15-4059-af57-8339087035ea	3846695e-c027-4da0-8b1d-a6b191184bdb
bcc2578e-0725-48f9-92c9-d02a43993be4	eb25dc25-4c42-471c-808e-958cfb950207
bcc2578e-0725-48f9-92c9-d02a43993be4	ed9a90cc-4275-42cd-ad58-7c2da467e8b7
bcc2578e-0725-48f9-92c9-d02a43993be4	6d903392-5c17-4938-90f0-dd09c26dce56
bcc2578e-0725-48f9-92c9-d02a43993be4	2c796032-a738-4d13-a77b-ba869aa7a506
bcc2578e-0725-48f9-92c9-d02a43993be4	18289685-62c3-499e-9b34-b299a1157390
bcc2578e-0725-48f9-92c9-d02a43993be4	ce5bc54f-dcde-4196-a524-b22ed68a46e9
bcc2578e-0725-48f9-92c9-d02a43993be4	06c4ab52-bbf4-42d3-b16f-c9078621d29b
bcc2578e-0725-48f9-92c9-d02a43993be4	f8e70d4d-dac2-4b99-a092-d84bbf47799b
bcc2578e-0725-48f9-92c9-d02a43993be4	cdbf6b4c-fc01-47b3-8837-41ce5ba063e7
bcc2578e-0725-48f9-92c9-d02a43993be4	d9985ab2-10c4-4342-a159-ef7ec07c0cc9
bcc2578e-0725-48f9-92c9-d02a43993be4	1384a771-b61a-4602-b296-193dd124c13d
bcc2578e-0725-48f9-92c9-d02a43993be4	773f52bf-251f-4f3d-99b7-1eb5a7b93936
bcc2578e-0725-48f9-92c9-d02a43993be4	6f28915a-24ff-4df6-a45c-688d7bed2f8e
bcc2578e-0725-48f9-92c9-d02a43993be4	f126ba99-3bb5-4929-9b2d-0e982a105297
bcc2578e-0725-48f9-92c9-d02a43993be4	04bac37d-e47b-4795-ad5a-ec975f87cbd2
bcc2578e-0725-48f9-92c9-d02a43993be4	e3a17f96-3484-4fda-b3a0-e816b78c7dc4
bcc2578e-0725-48f9-92c9-d02a43993be4	7a27dc03-2755-4c81-a208-2a8077f00ad3
bcc2578e-0725-48f9-92c9-d02a43993be4	2caeefa7-a619-4a93-ab32-cf17fb8bf960
bcc2578e-0725-48f9-92c9-d02a43993be4	0248f756-71a3-49ed-9f5c-a437d8a72231
bcc2578e-0725-48f9-92c9-d02a43993be4	09c0bd8c-da86-4980-84c4-831f5faae479
bcc2578e-0725-48f9-92c9-d02a43993be4	b596a43e-1260-4575-b6e0-13362ab70321
bcc2578e-0725-48f9-92c9-d02a43993be4	b0790ed4-525e-4a84-8f91-9a09e019cf19
bcc2578e-0725-48f9-92c9-d02a43993be4	5fea6920-8f98-4f4b-8626-1fdf37224dab
bcc2578e-0725-48f9-92c9-d02a43993be4	9cb438a6-acd2-42e3-bcfe-e880dcccb202
bcc2578e-0725-48f9-92c9-d02a43993be4	36e45620-ed8a-4a5e-94e2-1b9fad35fa2c
bcc2578e-0725-48f9-92c9-d02a43993be4	7264946f-064d-491c-b5a9-d4e5b3995684
bcc2578e-0725-48f9-92c9-d02a43993be4	1a6a1080-2a9b-47ea-8137-8d864930fca9
bcc2578e-0725-48f9-92c9-d02a43993be4	b85939f5-7573-4836-a50a-4bafa095c320
bcc2578e-0725-48f9-92c9-d02a43993be4	c5a91ac5-b09e-4629-902c-add64e2281b1
bcc2578e-0725-48f9-92c9-d02a43993be4	b3bf6fd1-dc43-480c-823c-2516b077c36b
bcc2578e-0725-48f9-92c9-d02a43993be4	77887b70-f418-4592-9496-832545531e9e
bcc2578e-0725-48f9-92c9-d02a43993be4	b399a1a9-7909-4e5d-9500-bc9e5a6cc060
bcc2578e-0725-48f9-92c9-d02a43993be4	7ce856e1-876d-4362-9f4a-e03845b3b10f
bcc2578e-0725-48f9-92c9-d02a43993be4	4e70e3cc-8ebc-4771-beab-e087c367bb98
bcc2578e-0725-48f9-92c9-d02a43993be4	9a6964ca-99f6-410c-9084-27da62f914a5
bcc2578e-0725-48f9-92c9-d02a43993be4	e48002ec-df46-40d7-ac49-8f827473b714
bcc2578e-0725-48f9-92c9-d02a43993be4	4feddf96-5250-4d9d-bb1d-6e9be1ad12c4
bcc2578e-0725-48f9-92c9-d02a43993be4	35d04aa7-293c-48d8-8f4a-f45e42ac3fd8
bcc2578e-0725-48f9-92c9-d02a43993be4	856b822a-968c-4a32-bee9-7c5b97dc61e8
bcc2578e-0725-48f9-92c9-d02a43993be4	588b9435-65a9-4a92-a6ab-c87d7149f45e
bcc2578e-0725-48f9-92c9-d02a43993be4	9496adc8-822f-4345-af3b-86c544573708
bcc2578e-0725-48f9-92c9-d02a43993be4	ed519d84-8901-4f10-9a4c-aa809de16ce2
bcc2578e-0725-48f9-92c9-d02a43993be4	0a19916b-0a2e-4a5b-8f70-6bde1509603c
bcc2578e-0725-48f9-92c9-d02a43993be4	be16bfd5-9d03-476e-80b8-55e4f1a612ae
bcc2578e-0725-48f9-92c9-d02a43993be4	8c4a6365-28c6-4190-a323-e477a647c6dd
bcc2578e-0725-48f9-92c9-d02a43993be4	04c9787a-7501-449b-b951-8a7d18ba0378
bcc2578e-0725-48f9-92c9-d02a43993be4	b7dcc95c-f5a9-4d53-893b-121a5bcb4189
bcc2578e-0725-48f9-92c9-d02a43993be4	540d7f21-bb2f-4ec2-8ff3-93d7ddb2cafc
bcc2578e-0725-48f9-92c9-d02a43993be4	12a8d917-2267-4d89-9100-b1d13d97c721
bcc2578e-0725-48f9-92c9-d02a43993be4	bde84374-d4de-446e-b970-19e86ea96cbd
bcc2578e-0725-48f9-92c9-d02a43993be4	34cd9607-aca8-4703-a79d-9883cf9fbd58
bcc2578e-0725-48f9-92c9-d02a43993be4	bd1a4870-caca-4526-b861-f3eaf6130972
bcc2578e-0725-48f9-92c9-d02a43993be4	4aa64e72-e6b7-46bc-bf06-ffc40d1215e8
bcc2578e-0725-48f9-92c9-d02a43993be4	dd9a295d-0589-4510-9517-cbdf8b70dc89
bcc2578e-0725-48f9-92c9-d02a43993be4	d2668617-7bb0-4dd6-b506-83d7caa19896
bcc2578e-0725-48f9-92c9-d02a43993be4	7afcf031-b197-4aa0-9029-fd713dd7e05b
bcc2578e-0725-48f9-92c9-d02a43993be4	0e024346-3ae4-4a16-b23f-ea9f3508b837
bcc2578e-0725-48f9-92c9-d02a43993be4	0239c8de-541f-47d0-ab1b-502fd2b5f3cf
bcc2578e-0725-48f9-92c9-d02a43993be4	d4f6560a-2d4a-4498-ae6d-98f7694fd528
bcc2578e-0725-48f9-92c9-d02a43993be4	497a55fe-a046-4392-9fca-d8a379e8e88c
bcc2578e-0725-48f9-92c9-d02a43993be4	20c947ac-906a-46e8-a8b0-4f3e85241eb7
bcc2578e-0725-48f9-92c9-d02a43993be4	aed7b841-2a73-41ae-952d-7e15a626999c
bcc2578e-0725-48f9-92c9-d02a43993be4	c4e1e821-2d64-463c-b8b9-d0959a229651
bcc2578e-0725-48f9-92c9-d02a43993be4	31bac17e-efd0-46eb-a938-5f7abae2a065
bcc2578e-0725-48f9-92c9-d02a43993be4	a3d83366-9b09-46e3-9662-524834307cbd
bcc2578e-0725-48f9-92c9-d02a43993be4	f6de0163-9bc5-406b-bd6f-db8f1180fe1e
bcc2578e-0725-48f9-92c9-d02a43993be4	f44533bc-9409-4931-b988-ef218d9c6d3a
bcc2578e-0725-48f9-92c9-d02a43993be4	0a60325a-8701-4904-b209-203276fe8be0
bcc2578e-0725-48f9-92c9-d02a43993be4	931d3625-b3ef-42cf-837c-2d6537fb0c1e
bcc2578e-0725-48f9-92c9-d02a43993be4	51c02415-a250-4879-a173-231d147ff0ad
bcc2578e-0725-48f9-92c9-d02a43993be4	690d0185-7e16-4f50-8b68-925c2f07a851
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	ed9a90cc-4275-42cd-ad58-7c2da467e8b7
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	f8e70d4d-dac2-4b99-a092-d84bbf47799b
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	9cb438a6-acd2-42e3-bcfe-e880dcccb202
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	cdbf6b4c-fc01-47b3-8837-41ce5ba063e7
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	12a8d917-2267-4d89-9100-b1d13d97c721
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	d9985ab2-10c4-4342-a159-ef7ec07c0cc9
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	36e45620-ed8a-4a5e-94e2-1b9fad35fa2c
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	1384a771-b61a-4602-b296-193dd124c13d
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	7264946f-064d-491c-b5a9-d4e5b3995684
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	6f28915a-24ff-4df6-a45c-688d7bed2f8e
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	b85939f5-7573-4836-a50a-4bafa095c320
88fef395-7c9e-48d3-a8a3-681ad4a0e528	8412a5f6-b4a3-4a62-83ee-8071123d7c72
3683891d-7774-4da8-a911-d99cca54b563	8412a5f6-b4a3-4a62-83ee-8071123d7c72
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2349496e-1373-481d-83bb-7bdd79543509
3683891d-7774-4da8-a911-d99cca54b563	2349496e-1373-481d-83bb-7bdd79543509
88fef395-7c9e-48d3-a8a3-681ad4a0e528	60ee9274-4b0e-4331-a670-7a7a9ae55191
3683891d-7774-4da8-a911-d99cca54b563	60ee9274-4b0e-4331-a670-7a7a9ae55191
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c9500745-6c99-439a-a637-654e3f453a4d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4ff6b3ee-5188-4ab2-97a5-851a9fbc6871
3683891d-7774-4da8-a911-d99cca54b563	4ff6b3ee-5188-4ab2-97a5-851a9fbc6871
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4109558d-d453-40fb-9db4-5a67c0c1395c
3683891d-7774-4da8-a911-d99cca54b563	4109558d-d453-40fb-9db4-5a67c0c1395c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d3114332-cedf-418a-ae25-22c4a90953a0
3683891d-7774-4da8-a911-d99cca54b563	d3114332-cedf-418a-ae25-22c4a90953a0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f8727703-2a6d-425d-b926-7429f8a819e4
3683891d-7774-4da8-a911-d99cca54b563	f8727703-2a6d-425d-b926-7429f8a819e4
dee400c3-0b5f-4e48-869d-32f42ffe3096	4ff6b3ee-5188-4ab2-97a5-851a9fbc6871
d9f3439a-4c15-4059-af57-8339087035ea	4ff6b3ee-5188-4ab2-97a5-851a9fbc6871
dee400c3-0b5f-4e48-869d-32f42ffe3096	4109558d-d453-40fb-9db4-5a67c0c1395c
d9f3439a-4c15-4059-af57-8339087035ea	4109558d-d453-40fb-9db4-5a67c0c1395c
dee400c3-0b5f-4e48-869d-32f42ffe3096	d3114332-cedf-418a-ae25-22c4a90953a0
d9f3439a-4c15-4059-af57-8339087035ea	d3114332-cedf-418a-ae25-22c4a90953a0
dee400c3-0b5f-4e48-869d-32f42ffe3096	f8727703-2a6d-425d-b926-7429f8a819e4
d9f3439a-4c15-4059-af57-8339087035ea	f8727703-2a6d-425d-b926-7429f8a819e4
bcc2578e-0725-48f9-92c9-d02a43993be4	4109558d-d453-40fb-9db4-5a67c0c1395c
bcc2578e-0725-48f9-92c9-d02a43993be4	f8727703-2a6d-425d-b926-7429f8a819e4
3f874866-ad21-4822-a537-5511e973d257	ed9a90cc-4275-42cd-ad58-7c2da467e8b7
3f874866-ad21-4822-a537-5511e973d257	6d903392-5c17-4938-90f0-dd09c26dce56
3f874866-ad21-4822-a537-5511e973d257	2c796032-a738-4d13-a77b-ba869aa7a506
3f874866-ad21-4822-a537-5511e973d257	f8e70d4d-dac2-4b99-a092-d84bbf47799b
3f874866-ad21-4822-a537-5511e973d257	cdbf6b4c-fc01-47b3-8837-41ce5ba063e7
3f874866-ad21-4822-a537-5511e973d257	d9985ab2-10c4-4342-a159-ef7ec07c0cc9
3f874866-ad21-4822-a537-5511e973d257	1384a771-b61a-4602-b296-193dd124c13d
3f874866-ad21-4822-a537-5511e973d257	773f52bf-251f-4f3d-99b7-1eb5a7b93936
3f874866-ad21-4822-a537-5511e973d257	6f28915a-24ff-4df6-a45c-688d7bed2f8e
3f874866-ad21-4822-a537-5511e973d257	b596a43e-1260-4575-b6e0-13362ab70321
3f874866-ad21-4822-a537-5511e973d257	9cb438a6-acd2-42e3-bcfe-e880dcccb202
3f874866-ad21-4822-a537-5511e973d257	36e45620-ed8a-4a5e-94e2-1b9fad35fa2c
3f874866-ad21-4822-a537-5511e973d257	7264946f-064d-491c-b5a9-d4e5b3995684
3f874866-ad21-4822-a537-5511e973d257	1a6a1080-2a9b-47ea-8137-8d864930fca9
3f874866-ad21-4822-a537-5511e973d257	b85939f5-7573-4836-a50a-4bafa095c320
3f874866-ad21-4822-a537-5511e973d257	12a8d917-2267-4d89-9100-b1d13d97c721
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a66b5b93-71af-4ea2-beef-3957b01f76cf
3683891d-7774-4da8-a911-d99cca54b563	a66b5b93-71af-4ea2-beef-3957b01f76cf
88fef395-7c9e-48d3-a8a3-681ad4a0e528	9e67cd90-9c5c-4fcf-9d3a-0f84a96345fd
3683891d-7774-4da8-a911-d99cca54b563	9e67cd90-9c5c-4fcf-9d3a-0f84a96345fd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d07e0c31-575f-432b-8a70-8b66e22c06f1
3683891d-7774-4da8-a911-d99cca54b563	d07e0c31-575f-432b-8a70-8b66e22c06f1
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a084d420-3dd1-40ba-b7e9-74b0bdc41e75
88fef395-7c9e-48d3-a8a3-681ad4a0e528	35f2a0e5-54ff-47a5-876f-6f8b7b6c27ef
3683891d-7774-4da8-a911-d99cca54b563	35f2a0e5-54ff-47a5-876f-6f8b7b6c27ef
88fef395-7c9e-48d3-a8a3-681ad4a0e528	f74eb6fe-6c38-4657-b88f-2bb6c5ade721
3683891d-7774-4da8-a911-d99cca54b563	f74eb6fe-6c38-4657-b88f-2bb6c5ade721
88fef395-7c9e-48d3-a8a3-681ad4a0e528	56de5430-9538-45ce-b428-bbef565c2c79
3683891d-7774-4da8-a911-d99cca54b563	56de5430-9538-45ce-b428-bbef565c2c79
88fef395-7c9e-48d3-a8a3-681ad4a0e528	aea0d97c-7a9f-4ba0-b608-10f2ef4ec412
3683891d-7774-4da8-a911-d99cca54b563	aea0d97c-7a9f-4ba0-b608-10f2ef4ec412
dee400c3-0b5f-4e48-869d-32f42ffe3096	a66b5b93-71af-4ea2-beef-3957b01f76cf
dee400c3-0b5f-4e48-869d-32f42ffe3096	9e67cd90-9c5c-4fcf-9d3a-0f84a96345fd
dee400c3-0b5f-4e48-869d-32f42ffe3096	d07e0c31-575f-432b-8a70-8b66e22c06f1
dee400c3-0b5f-4e48-869d-32f42ffe3096	35f2a0e5-54ff-47a5-876f-6f8b7b6c27ef
dee400c3-0b5f-4e48-869d-32f42ffe3096	f74eb6fe-6c38-4657-b88f-2bb6c5ade721
dee400c3-0b5f-4e48-869d-32f42ffe3096	56de5430-9538-45ce-b428-bbef565c2c79
dee400c3-0b5f-4e48-869d-32f42ffe3096	aea0d97c-7a9f-4ba0-b608-10f2ef4ec412
bcc2578e-0725-48f9-92c9-d02a43993be4	35f2a0e5-54ff-47a5-876f-6f8b7b6c27ef
bcc2578e-0725-48f9-92c9-d02a43993be4	f74eb6fe-6c38-4657-b88f-2bb6c5ade721
bcc2578e-0725-48f9-92c9-d02a43993be4	aea0d97c-7a9f-4ba0-b608-10f2ef4ec412
88fef395-7c9e-48d3-a8a3-681ad4a0e528	56255423-0142-41d2-a109-bdcf26995119
3683891d-7774-4da8-a911-d99cca54b563	56255423-0142-41d2-a109-bdcf26995119
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d6ea92d3-5ddd-44b2-8607-08a268f1d26a
3683891d-7774-4da8-a911-d99cca54b563	d6ea92d3-5ddd-44b2-8607-08a268f1d26a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2662a9d8-b18f-4baa-8d2c-7e0df2fc0b88
3683891d-7774-4da8-a911-d99cca54b563	2662a9d8-b18f-4baa-8d2c-7e0df2fc0b88
88fef395-7c9e-48d3-a8a3-681ad4a0e528	02b503a7-b2d1-44f2-b244-de948fe11853
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b29d0531-ca1e-46a8-89b4-50aa9bff3189
3683891d-7774-4da8-a911-d99cca54b563	b29d0531-ca1e-46a8-89b4-50aa9bff3189
88fef395-7c9e-48d3-a8a3-681ad4a0e528	bca27f71-13da-45e9-aac3-76d5658f96b9
3683891d-7774-4da8-a911-d99cca54b563	bca27f71-13da-45e9-aac3-76d5658f96b9
88fef395-7c9e-48d3-a8a3-681ad4a0e528	aff75587-8fa1-4220-998d-a66ddd726e94
3683891d-7774-4da8-a911-d99cca54b563	aff75587-8fa1-4220-998d-a66ddd726e94
88fef395-7c9e-48d3-a8a3-681ad4a0e528	55552f94-512b-455c-bf7e-046aa7d6a9c8
3683891d-7774-4da8-a911-d99cca54b563	55552f94-512b-455c-bf7e-046aa7d6a9c8
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0d082f86-d593-472e-80d3-c04130e661e0
3683891d-7774-4da8-a911-d99cca54b563	0d082f86-d593-472e-80d3-c04130e661e0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6520c03e-ac88-43a2-93d2-4a4424c808d1
3683891d-7774-4da8-a911-d99cca54b563	6520c03e-ac88-43a2-93d2-4a4424c808d1
88fef395-7c9e-48d3-a8a3-681ad4a0e528	69fa4899-1a15-4196-8f98-58a7aa4d99de
3683891d-7774-4da8-a911-d99cca54b563	69fa4899-1a15-4196-8f98-58a7aa4d99de
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1b9f3b37-367e-4f00-b1d8-3d97b9d01d6e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e269c149-16b2-4936-a2db-6c0e044301ab
3683891d-7774-4da8-a911-d99cca54b563	e269c149-16b2-4936-a2db-6c0e044301ab
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d6cffac1-d345-49da-b861-f42d98e95e01
3683891d-7774-4da8-a911-d99cca54b563	d6cffac1-d345-49da-b861-f42d98e95e01
88fef395-7c9e-48d3-a8a3-681ad4a0e528	54b7b8b1-eb20-43d1-aebf-f96d3dacad80
3683891d-7774-4da8-a911-d99cca54b563	54b7b8b1-eb20-43d1-aebf-f96d3dacad80
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d4fe964e-3e7e-4b6c-a4f9-7db54f1763d1
3683891d-7774-4da8-a911-d99cca54b563	d4fe964e-3e7e-4b6c-a4f9-7db54f1763d1
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2c01f6ec-76c9-4cfd-8f29-969b292b5bd0
3683891d-7774-4da8-a911-d99cca54b563	2c01f6ec-76c9-4cfd-8f29-969b292b5bd0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	dd0a36a1-1100-40ab-8a26-1850f7e7de0c
3683891d-7774-4da8-a911-d99cca54b563	dd0a36a1-1100-40ab-8a26-1850f7e7de0c
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a0445e8d-bc7d-4d18-b6b2-eda7c50b82c1
3683891d-7774-4da8-a911-d99cca54b563	a0445e8d-bc7d-4d18-b6b2-eda7c50b82c1
88fef395-7c9e-48d3-a8a3-681ad4a0e528	287b5c02-be61-4bec-9079-990303c0b281
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1e793dd8-0c86-4d19-80f0-5aab019ab441
3683891d-7774-4da8-a911-d99cca54b563	1e793dd8-0c86-4d19-80f0-5aab019ab441
88fef395-7c9e-48d3-a8a3-681ad4a0e528	9dfce525-78d7-43ba-ae23-c55a21d22bd2
3683891d-7774-4da8-a911-d99cca54b563	9dfce525-78d7-43ba-ae23-c55a21d22bd2
88fef395-7c9e-48d3-a8a3-681ad4a0e528	731210fb-2efc-4a18-87d3-5ecbbd168f5d
3683891d-7774-4da8-a911-d99cca54b563	731210fb-2efc-4a18-87d3-5ecbbd168f5d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	061e07b5-6e57-4635-92a8-030c18891b6f
3683891d-7774-4da8-a911-d99cca54b563	061e07b5-6e57-4635-92a8-030c18891b6f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d5879f9c-11ba-48b6-991a-558794eb0790
3683891d-7774-4da8-a911-d99cca54b563	d5879f9c-11ba-48b6-991a-558794eb0790
88fef395-7c9e-48d3-a8a3-681ad4a0e528	01317097-388d-4a45-859c-44523dedb22e
3683891d-7774-4da8-a911-d99cca54b563	01317097-388d-4a45-859c-44523dedb22e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	584ebdb6-55dd-42a4-a7b4-9f5f3d379f0a
3683891d-7774-4da8-a911-d99cca54b563	584ebdb6-55dd-42a4-a7b4-9f5f3d379f0a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	db9dc48e-8140-4e94-9950-b06c9ee07f15
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4ae553fa-f5b0-4e50-bf3e-9da934784eb1
3683891d-7774-4da8-a911-d99cca54b563	4ae553fa-f5b0-4e50-bf3e-9da934784eb1
88fef395-7c9e-48d3-a8a3-681ad4a0e528	acb6a0c5-8988-48e3-afa4-25e54e83a0a0
3683891d-7774-4da8-a911-d99cca54b563	acb6a0c5-8988-48e3-afa4-25e54e83a0a0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	18c1dfd2-2a77-4e9c-a642-db1496723d6e
3683891d-7774-4da8-a911-d99cca54b563	18c1dfd2-2a77-4e9c-a642-db1496723d6e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1daef2ec-1f99-4f62-aba4-f4c44555f2a4
3683891d-7774-4da8-a911-d99cca54b563	1daef2ec-1f99-4f62-aba4-f4c44555f2a4
88fef395-7c9e-48d3-a8a3-681ad4a0e528	75564e7d-dca2-41e4-ab34-eb4fa0b57719
3683891d-7774-4da8-a911-d99cca54b563	75564e7d-dca2-41e4-ab34-eb4fa0b57719
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2a6d34d3-68d9-4c32-83df-42623af50fe7
3683891d-7774-4da8-a911-d99cca54b563	2a6d34d3-68d9-4c32-83df-42623af50fe7
88fef395-7c9e-48d3-a8a3-681ad4a0e528	923437bf-86bc-4a4e-b05c-c65cf56ef907
3683891d-7774-4da8-a911-d99cca54b563	923437bf-86bc-4a4e-b05c-c65cf56ef907
88fef395-7c9e-48d3-a8a3-681ad4a0e528	5e0d9134-1e27-4d2e-9c51-24412e9d2ecc
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c65b3ec5-6f83-4a11-a32f-94d80841b5a5
3683891d-7774-4da8-a911-d99cca54b563	c65b3ec5-6f83-4a11-a32f-94d80841b5a5
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c2e46390-ff88-48df-92e5-85ac76f4a7fd
3683891d-7774-4da8-a911-d99cca54b563	c2e46390-ff88-48df-92e5-85ac76f4a7fd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ba0b6cb6-50a6-45b1-9d28-ecaa7609a5b3
3683891d-7774-4da8-a911-d99cca54b563	ba0b6cb6-50a6-45b1-9d28-ecaa7609a5b3
88fef395-7c9e-48d3-a8a3-681ad4a0e528	fe8ac5ff-20a2-403d-a2a2-4ddea53f87ea
3683891d-7774-4da8-a911-d99cca54b563	fe8ac5ff-20a2-403d-a2a2-4ddea53f87ea
dee400c3-0b5f-4e48-869d-32f42ffe3096	56255423-0142-41d2-a109-bdcf26995119
dee400c3-0b5f-4e48-869d-32f42ffe3096	d6ea92d3-5ddd-44b2-8607-08a268f1d26a
dee400c3-0b5f-4e48-869d-32f42ffe3096	2662a9d8-b18f-4baa-8d2c-7e0df2fc0b88
dee400c3-0b5f-4e48-869d-32f42ffe3096	b29d0531-ca1e-46a8-89b4-50aa9bff3189
dee400c3-0b5f-4e48-869d-32f42ffe3096	bca27f71-13da-45e9-aac3-76d5658f96b9
dee400c3-0b5f-4e48-869d-32f42ffe3096	aff75587-8fa1-4220-998d-a66ddd726e94
dee400c3-0b5f-4e48-869d-32f42ffe3096	55552f94-512b-455c-bf7e-046aa7d6a9c8
dee400c3-0b5f-4e48-869d-32f42ffe3096	0d082f86-d593-472e-80d3-c04130e661e0
dee400c3-0b5f-4e48-869d-32f42ffe3096	6520c03e-ac88-43a2-93d2-4a4424c808d1
dee400c3-0b5f-4e48-869d-32f42ffe3096	69fa4899-1a15-4196-8f98-58a7aa4d99de
dee400c3-0b5f-4e48-869d-32f42ffe3096	e269c149-16b2-4936-a2db-6c0e044301ab
dee400c3-0b5f-4e48-869d-32f42ffe3096	d6cffac1-d345-49da-b861-f42d98e95e01
dee400c3-0b5f-4e48-869d-32f42ffe3096	54b7b8b1-eb20-43d1-aebf-f96d3dacad80
dee400c3-0b5f-4e48-869d-32f42ffe3096	d4fe964e-3e7e-4b6c-a4f9-7db54f1763d1
dee400c3-0b5f-4e48-869d-32f42ffe3096	2c01f6ec-76c9-4cfd-8f29-969b292b5bd0
dee400c3-0b5f-4e48-869d-32f42ffe3096	dd0a36a1-1100-40ab-8a26-1850f7e7de0c
dee400c3-0b5f-4e48-869d-32f42ffe3096	a0445e8d-bc7d-4d18-b6b2-eda7c50b82c1
dee400c3-0b5f-4e48-869d-32f42ffe3096	1e793dd8-0c86-4d19-80f0-5aab019ab441
dee400c3-0b5f-4e48-869d-32f42ffe3096	9dfce525-78d7-43ba-ae23-c55a21d22bd2
dee400c3-0b5f-4e48-869d-32f42ffe3096	731210fb-2efc-4a18-87d3-5ecbbd168f5d
dee400c3-0b5f-4e48-869d-32f42ffe3096	061e07b5-6e57-4635-92a8-030c18891b6f
dee400c3-0b5f-4e48-869d-32f42ffe3096	75564e7d-dca2-41e4-ab34-eb4fa0b57719
dee400c3-0b5f-4e48-869d-32f42ffe3096	2a6d34d3-68d9-4c32-83df-42623af50fe7
dee400c3-0b5f-4e48-869d-32f42ffe3096	923437bf-86bc-4a4e-b05c-c65cf56ef907
dee400c3-0b5f-4e48-869d-32f42ffe3096	c65b3ec5-6f83-4a11-a32f-94d80841b5a5
dee400c3-0b5f-4e48-869d-32f42ffe3096	c2e46390-ff88-48df-92e5-85ac76f4a7fd
dee400c3-0b5f-4e48-869d-32f42ffe3096	ba0b6cb6-50a6-45b1-9d28-ecaa7609a5b3
dee400c3-0b5f-4e48-869d-32f42ffe3096	fe8ac5ff-20a2-403d-a2a2-4ddea53f87ea
dee400c3-0b5f-4e48-869d-32f42ffe3096	4ae553fa-f5b0-4e50-bf3e-9da934784eb1
dee400c3-0b5f-4e48-869d-32f42ffe3096	acb6a0c5-8988-48e3-afa4-25e54e83a0a0
dee400c3-0b5f-4e48-869d-32f42ffe3096	1daef2ec-1f99-4f62-aba4-f4c44555f2a4
d9f3439a-4c15-4059-af57-8339087035ea	584ebdb6-55dd-42a4-a7b4-9f5f3d379f0a
d9f3439a-4c15-4059-af57-8339087035ea	4ae553fa-f5b0-4e50-bf3e-9da934784eb1
d9f3439a-4c15-4059-af57-8339087035ea	acb6a0c5-8988-48e3-afa4-25e54e83a0a0
d9f3439a-4c15-4059-af57-8339087035ea	1daef2ec-1f99-4f62-aba4-f4c44555f2a4
bcc2578e-0725-48f9-92c9-d02a43993be4	fe8ac5ff-20a2-403d-a2a2-4ddea53f87ea
bcc2578e-0725-48f9-92c9-d02a43993be4	923437bf-86bc-4a4e-b05c-c65cf56ef907
bcc2578e-0725-48f9-92c9-d02a43993be4	c2e46390-ff88-48df-92e5-85ac76f4a7fd
bcc2578e-0725-48f9-92c9-d02a43993be4	d4fe964e-3e7e-4b6c-a4f9-7db54f1763d1
bcc2578e-0725-48f9-92c9-d02a43993be4	d6cffac1-d345-49da-b861-f42d98e95e01
bcc2578e-0725-48f9-92c9-d02a43993be4	061e07b5-6e57-4635-92a8-030c18891b6f
bcc2578e-0725-48f9-92c9-d02a43993be4	9dfce525-78d7-43ba-ae23-c55a21d22bd2
bcc2578e-0725-48f9-92c9-d02a43993be4	55552f94-512b-455c-bf7e-046aa7d6a9c8
bcc2578e-0725-48f9-92c9-d02a43993be4	bca27f71-13da-45e9-aac3-76d5658f96b9
bcc2578e-0725-48f9-92c9-d02a43993be4	1daef2ec-1f99-4f62-aba4-f4c44555f2a4
bcc2578e-0725-48f9-92c9-d02a43993be4	91dbac8b-2882-4606-b691-e58551c49789
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2795bcfa-d66b-4b5e-b40b-858e241bbbb2
3683891d-7774-4da8-a911-d99cca54b563	2795bcfa-d66b-4b5e-b40b-858e241bbbb2
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e82d2564-9568-4f05-85f2-6ea5aef642c5
3683891d-7774-4da8-a911-d99cca54b563	e82d2564-9568-4f05-85f2-6ea5aef642c5
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0e39e7a7-92d4-4785-a423-99e3c66488c0
3683891d-7774-4da8-a911-d99cca54b563	0e39e7a7-92d4-4785-a423-99e3c66488c0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d44260e5-81c2-4ea5-8133-bcd9ecb65f67
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1fa7756f-2a72-4340-9165-5404ee1f0d12
3683891d-7774-4da8-a911-d99cca54b563	1fa7756f-2a72-4340-9165-5404ee1f0d12
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6a27e0ae-e382-47e7-9c89-32ff878031a0
3683891d-7774-4da8-a911-d99cca54b563	6a27e0ae-e382-47e7-9c89-32ff878031a0
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b9569718-9414-4492-9d22-d77204674378
3683891d-7774-4da8-a911-d99cca54b563	b9569718-9414-4492-9d22-d77204674378
88fef395-7c9e-48d3-a8a3-681ad4a0e528	4c2198ac-2451-4a6e-9018-81b901b4e968
3683891d-7774-4da8-a911-d99cca54b563	4c2198ac-2451-4a6e-9018-81b901b4e968
88fef395-7c9e-48d3-a8a3-681ad4a0e528	04759619-0310-4075-9ccb-221569bca560
3683891d-7774-4da8-a911-d99cca54b563	04759619-0310-4075-9ccb-221569bca560
88fef395-7c9e-48d3-a8a3-681ad4a0e528	40108c2d-fe0e-41c2-8324-21e377e3672e
3683891d-7774-4da8-a911-d99cca54b563	40108c2d-fe0e-41c2-8324-21e377e3672e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	5c67f844-0727-4f66-9312-b5239bb0b472
3683891d-7774-4da8-a911-d99cca54b563	5c67f844-0727-4f66-9312-b5239bb0b472
88fef395-7c9e-48d3-a8a3-681ad4a0e528	9a1d9e10-e3ce-4b9c-9c48-2b59cb53ac40
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7ba1674c-1b4f-4c87-b7a8-a92f0fbfa9a4
3683891d-7774-4da8-a911-d99cca54b563	7ba1674c-1b4f-4c87-b7a8-a92f0fbfa9a4
88fef395-7c9e-48d3-a8a3-681ad4a0e528	261af01e-859a-4647-8a4d-00e8538539ec
3683891d-7774-4da8-a911-d99cca54b563	261af01e-859a-4647-8a4d-00e8538539ec
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b411c850-d813-42c5-9d41-95914f669dee
3683891d-7774-4da8-a911-d99cca54b563	b411c850-d813-42c5-9d41-95914f669dee
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2faa59f0-ee5e-4411-b59d-91f10e0098f6
3683891d-7774-4da8-a911-d99cca54b563	2faa59f0-ee5e-4411-b59d-91f10e0098f6
88fef395-7c9e-48d3-a8a3-681ad4a0e528	75ce8716-2b09-4b05-85e0-5fb519d7c92b
3683891d-7774-4da8-a911-d99cca54b563	75ce8716-2b09-4b05-85e0-5fb519d7c92b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	723e1dac-159b-4409-9599-b9b85e6b2b16
3683891d-7774-4da8-a911-d99cca54b563	723e1dac-159b-4409-9599-b9b85e6b2b16
88fef395-7c9e-48d3-a8a3-681ad4a0e528	cca953d8-b0e1-4c14-a967-a9885cc13199
3683891d-7774-4da8-a911-d99cca54b563	cca953d8-b0e1-4c14-a967-a9885cc13199
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e0576a38-c36b-4a38-9f16-ce55a880b527
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ecef59aa-ac81-4c29-a775-0206e0ea37dd
3683891d-7774-4da8-a911-d99cca54b563	ecef59aa-ac81-4c29-a775-0206e0ea37dd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2d19416c-1b3b-4b12-b19a-a56582ebcd47
3683891d-7774-4da8-a911-d99cca54b563	2d19416c-1b3b-4b12-b19a-a56582ebcd47
88fef395-7c9e-48d3-a8a3-681ad4a0e528	07eb4cdd-55dd-4b70-b5d7-42b84d1973ef
3683891d-7774-4da8-a911-d99cca54b563	07eb4cdd-55dd-4b70-b5d7-42b84d1973ef
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a5f9a40e-7db0-46a8-80f4-61693bdc1717
3683891d-7774-4da8-a911-d99cca54b563	a5f9a40e-7db0-46a8-80f4-61693bdc1717
88fef395-7c9e-48d3-a8a3-681ad4a0e528	5c7054eb-4a9e-4426-a57e-45f6f4159ae3
3683891d-7774-4da8-a911-d99cca54b563	5c7054eb-4a9e-4426-a57e-45f6f4159ae3
88fef395-7c9e-48d3-a8a3-681ad4a0e528	347b7e28-e31f-4fa0-b416-4f40da14a1bb
3683891d-7774-4da8-a911-d99cca54b563	347b7e28-e31f-4fa0-b416-4f40da14a1bb
88fef395-7c9e-48d3-a8a3-681ad4a0e528	bc84ed9c-af07-4381-91f3-cc662426ecc7
3683891d-7774-4da8-a911-d99cca54b563	bc84ed9c-af07-4381-91f3-cc662426ecc7
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3034b2fc-e3ec-492c-958a-0f5ff754362a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	44efb53f-0990-4fd9-bd58-84d40f261c29
3683891d-7774-4da8-a911-d99cca54b563	44efb53f-0990-4fd9-bd58-84d40f261c29
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1e1badd9-00fb-49d9-ad3c-f70c01ba6542
3683891d-7774-4da8-a911-d99cca54b563	1e1badd9-00fb-49d9-ad3c-f70c01ba6542
88fef395-7c9e-48d3-a8a3-681ad4a0e528	598280fc-c6d8-42f3-887e-80b67a184d23
3683891d-7774-4da8-a911-d99cca54b563	598280fc-c6d8-42f3-887e-80b67a184d23
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e7678a2a-fed2-4a3c-ac9a-d9135eaaae5f
3683891d-7774-4da8-a911-d99cca54b563	e7678a2a-fed2-4a3c-ac9a-d9135eaaae5f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d0e59e1b-60bd-4370-80a7-103fe3e0279f
3683891d-7774-4da8-a911-d99cca54b563	d0e59e1b-60bd-4370-80a7-103fe3e0279f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ea0437cf-93a0-46c3-81bf-304c29810c89
3683891d-7774-4da8-a911-d99cca54b563	ea0437cf-93a0-46c3-81bf-304c29810c89
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6604406c-b9f6-48b6-a4cd-e90cee653eda
3683891d-7774-4da8-a911-d99cca54b563	6604406c-b9f6-48b6-a4cd-e90cee653eda
88fef395-7c9e-48d3-a8a3-681ad4a0e528	ecb5781e-bb32-44af-834f-7c851d493ced
88fef395-7c9e-48d3-a8a3-681ad4a0e528	856a4d88-133c-4b2d-8634-82137b1f8929
3683891d-7774-4da8-a911-d99cca54b563	856a4d88-133c-4b2d-8634-82137b1f8929
88fef395-7c9e-48d3-a8a3-681ad4a0e528	12ecc80b-eff3-40d6-85dc-83076fbce77d
3683891d-7774-4da8-a911-d99cca54b563	12ecc80b-eff3-40d6-85dc-83076fbce77d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	bb48f11b-1f2b-43d7-a144-603b71c919de
3683891d-7774-4da8-a911-d99cca54b563	bb48f11b-1f2b-43d7-a144-603b71c919de
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c6a3682e-7dad-4491-b341-dc61c51b535f
3683891d-7774-4da8-a911-d99cca54b563	c6a3682e-7dad-4491-b341-dc61c51b535f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d541cc76-ce57-4a17-8018-03c81c02bc78
3683891d-7774-4da8-a911-d99cca54b563	d541cc76-ce57-4a17-8018-03c81c02bc78
88fef395-7c9e-48d3-a8a3-681ad4a0e528	08a7d138-b591-40a6-a200-d6d7b1730dba
3683891d-7774-4da8-a911-d99cca54b563	08a7d138-b591-40a6-a200-d6d7b1730dba
88fef395-7c9e-48d3-a8a3-681ad4a0e528	8ee0901e-29a1-43bb-8984-88db4ed81f75
3683891d-7774-4da8-a911-d99cca54b563	8ee0901e-29a1-43bb-8984-88db4ed81f75
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c192f9f6-9d13-460b-a761-6d3df3260c9a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	32b1b394-f782-4d23-ace6-91b7888bf406
3683891d-7774-4da8-a911-d99cca54b563	32b1b394-f782-4d23-ace6-91b7888bf406
88fef395-7c9e-48d3-a8a3-681ad4a0e528	fc04db6f-68c2-4a01-8940-8f9c4a944934
3683891d-7774-4da8-a911-d99cca54b563	fc04db6f-68c2-4a01-8940-8f9c4a944934
88fef395-7c9e-48d3-a8a3-681ad4a0e528	fe89f676-d9ca-4f8d-acb7-faa283d11f25
3683891d-7774-4da8-a911-d99cca54b563	fe89f676-d9ca-4f8d-acb7-faa283d11f25
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d9e657bc-12be-46ac-9210-2ca28ccb4174
3683891d-7774-4da8-a911-d99cca54b563	d9e657bc-12be-46ac-9210-2ca28ccb4174
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2ecfc51a-6031-4015-87de-2b16b076aa35
3683891d-7774-4da8-a911-d99cca54b563	2ecfc51a-6031-4015-87de-2b16b076aa35
88fef395-7c9e-48d3-a8a3-681ad4a0e528	e238109b-8b1f-4a05-864c-22037b7869e6
3683891d-7774-4da8-a911-d99cca54b563	e238109b-8b1f-4a05-864c-22037b7869e6
88fef395-7c9e-48d3-a8a3-681ad4a0e528	0bfc03f1-6975-43b2-a4ca-4f7cf463d27d
3683891d-7774-4da8-a911-d99cca54b563	0bfc03f1-6975-43b2-a4ca-4f7cf463d27d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6b0bbac5-20e0-40e6-8353-5bc58f123207
88fef395-7c9e-48d3-a8a3-681ad4a0e528	a0a7b1ef-1b26-49a1-bb32-9570eab95ea6
3683891d-7774-4da8-a911-d99cca54b563	a0a7b1ef-1b26-49a1-bb32-9570eab95ea6
88fef395-7c9e-48d3-a8a3-681ad4a0e528	03f3e3b9-9e02-40e2-ae8f-451a3c83f69b
3683891d-7774-4da8-a911-d99cca54b563	03f3e3b9-9e02-40e2-ae8f-451a3c83f69b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	190a3e9a-8f85-482d-af8f-da118c4fea78
3683891d-7774-4da8-a911-d99cca54b563	190a3e9a-8f85-482d-af8f-da118c4fea78
88fef395-7c9e-48d3-a8a3-681ad4a0e528	479756f4-0099-463d-b512-e289d4570ef7
3683891d-7774-4da8-a911-d99cca54b563	479756f4-0099-463d-b512-e289d4570ef7
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d309c1ee-e768-40a0-b7a3-f9beb24e7bab
3683891d-7774-4da8-a911-d99cca54b563	d309c1ee-e768-40a0-b7a3-f9beb24e7bab
88fef395-7c9e-48d3-a8a3-681ad4a0e528	254b71a2-0f63-4cce-868d-c353d4b268b3
3683891d-7774-4da8-a911-d99cca54b563	254b71a2-0f63-4cce-868d-c353d4b268b3
88fef395-7c9e-48d3-a8a3-681ad4a0e528	372c6bec-3646-4a95-ba68-f322ae5f40b4
3683891d-7774-4da8-a911-d99cca54b563	372c6bec-3646-4a95-ba68-f322ae5f40b4
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b28d225e-dd31-4449-8696-c91772cceeba
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b7319f5f-6589-4a70-a389-573761a7eb24
3683891d-7774-4da8-a911-d99cca54b563	b7319f5f-6589-4a70-a389-573761a7eb24
88fef395-7c9e-48d3-a8a3-681ad4a0e528	75cd0b9c-99ba-4304-a841-fad3cf8e938f
3683891d-7774-4da8-a911-d99cca54b563	75cd0b9c-99ba-4304-a841-fad3cf8e938f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	75028c6f-a264-4fff-bb81-d6b4a58bb897
3683891d-7774-4da8-a911-d99cca54b563	75028c6f-a264-4fff-bb81-d6b4a58bb897
88fef395-7c9e-48d3-a8a3-681ad4a0e528	c0770f3b-d633-4213-a464-661d9d0b8919
3683891d-7774-4da8-a911-d99cca54b563	c0770f3b-d633-4213-a464-661d9d0b8919
88fef395-7c9e-48d3-a8a3-681ad4a0e528	28d1586f-8568-4327-b557-257c81491ac6
3683891d-7774-4da8-a911-d99cca54b563	28d1586f-8568-4327-b557-257c81491ac6
88fef395-7c9e-48d3-a8a3-681ad4a0e528	19625fb1-8dc1-4ae3-bcbf-bad83400dafa
88fef395-7c9e-48d3-a8a3-681ad4a0e528	8cdcf4d2-21ae-48b7-9fe3-31cb7dd5161d
3683891d-7774-4da8-a911-d99cca54b563	8cdcf4d2-21ae-48b7-9fe3-31cb7dd5161d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6d48ded0-6060-454a-a9b3-103dbf0a8d0d
3683891d-7774-4da8-a911-d99cca54b563	6d48ded0-6060-454a-a9b3-103dbf0a8d0d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	26248ce4-59d1-4c6f-bdfe-6b6dc755f72b
3683891d-7774-4da8-a911-d99cca54b563	26248ce4-59d1-4c6f-bdfe-6b6dc755f72b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	221fae93-8f70-44c3-8729-cd0bab6aca0f
3683891d-7774-4da8-a911-d99cca54b563	221fae93-8f70-44c3-8729-cd0bab6aca0f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	38894bf4-da50-4589-a905-ff501bb30172
3683891d-7774-4da8-a911-d99cca54b563	38894bf4-da50-4589-a905-ff501bb30172
88fef395-7c9e-48d3-a8a3-681ad4a0e528	8c62410f-23b5-4b94-90cf-c96e3731b5ee
3683891d-7774-4da8-a911-d99cca54b563	8c62410f-23b5-4b94-90cf-c96e3731b5ee
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2aa49e12-8472-4ae8-9e49-5405bc30122f
3683891d-7774-4da8-a911-d99cca54b563	2aa49e12-8472-4ae8-9e49-5405bc30122f
88fef395-7c9e-48d3-a8a3-681ad4a0e528	84a16177-0ede-4a7f-b887-2ddbc6ce3a45
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1f6ef74c-24bb-4fd2-b0ca-0677e09978dd
3683891d-7774-4da8-a911-d99cca54b563	1f6ef74c-24bb-4fd2-b0ca-0677e09978dd
88fef395-7c9e-48d3-a8a3-681ad4a0e528	bf8b7198-20c3-458b-bcf9-9fa9324856d4
3683891d-7774-4da8-a911-d99cca54b563	bf8b7198-20c3-458b-bcf9-9fa9324856d4
88fef395-7c9e-48d3-a8a3-681ad4a0e528	bc9b986e-fabb-409b-aaa1-895459084a5e
3683891d-7774-4da8-a911-d99cca54b563	bc9b986e-fabb-409b-aaa1-895459084a5e
88fef395-7c9e-48d3-a8a3-681ad4a0e528	62e4a9c5-f25d-41a1-9803-29e039ebf928
3683891d-7774-4da8-a911-d99cca54b563	62e4a9c5-f25d-41a1-9803-29e039ebf928
dee400c3-0b5f-4e48-869d-32f42ffe3096	e7678a2a-fed2-4a3c-ac9a-d9135eaaae5f
dee400c3-0b5f-4e48-869d-32f42ffe3096	75cd0b9c-99ba-4304-a841-fad3cf8e938f
dee400c3-0b5f-4e48-869d-32f42ffe3096	432719c8-efad-4c98-8877-6bf5164e21ea
dee400c3-0b5f-4e48-869d-32f42ffe3096	d9e657bc-12be-46ac-9210-2ca28ccb4174
dee400c3-0b5f-4e48-869d-32f42ffe3096	a5f9a40e-7db0-46a8-80f4-61693bdc1717
dee400c3-0b5f-4e48-869d-32f42ffe3096	3f5a135c-3cc7-4953-83b0-5d921640bfe9
dee400c3-0b5f-4e48-869d-32f42ffe3096	c6a3682e-7dad-4491-b341-dc61c51b535f
dee400c3-0b5f-4e48-869d-32f42ffe3096	62e4a9c5-f25d-41a1-9803-29e039ebf928
dee400c3-0b5f-4e48-869d-32f42ffe3096	221fae93-8f70-44c3-8729-cd0bab6aca0f
dee400c3-0b5f-4e48-869d-32f42ffe3096	4c2198ac-2451-4a6e-9018-81b901b4e968
dee400c3-0b5f-4e48-869d-32f42ffe3096	54d55d13-34f5-4a35-9eaa-994ab44949b1
dee400c3-0b5f-4e48-869d-32f42ffe3096	2faa59f0-ee5e-4411-b59d-91f10e0098f6
dee400c3-0b5f-4e48-869d-32f42ffe3096	479756f4-0099-463d-b512-e289d4570ef7
dee400c3-0b5f-4e48-869d-32f42ffe3096	bc84ed9c-af07-4381-91f3-cc662426ecc7
dee400c3-0b5f-4e48-869d-32f42ffe3096	b027c6d0-45e5-4c92-8609-759dec2cbbd2
dee400c3-0b5f-4e48-869d-32f42ffe3096	aaccbe3c-0e94-44a1-bddf-9e2be68c4188
dee400c3-0b5f-4e48-869d-32f42ffe3096	8ee0901e-29a1-43bb-8984-88db4ed81f75
dee400c3-0b5f-4e48-869d-32f42ffe3096	cca953d8-b0e1-4c14-a967-a9885cc13199
dee400c3-0b5f-4e48-869d-32f42ffe3096	372c6bec-3646-4a95-ba68-f322ae5f40b4
dee400c3-0b5f-4e48-869d-32f42ffe3096	6604406c-b9f6-48b6-a4cd-e90cee653eda
dee400c3-0b5f-4e48-869d-32f42ffe3096	2aa49e12-8472-4ae8-9e49-5405bc30122f
dee400c3-0b5f-4e48-869d-32f42ffe3096	28d1586f-8568-4327-b557-257c81491ac6
dee400c3-0b5f-4e48-869d-32f42ffe3096	0e39e7a7-92d4-4785-a423-99e3c66488c0
dee400c3-0b5f-4e48-869d-32f42ffe3096	598280fc-c6d8-42f3-887e-80b67a184d23
dee400c3-0b5f-4e48-869d-32f42ffe3096	b7319f5f-6589-4a70-a389-573761a7eb24
dee400c3-0b5f-4e48-869d-32f42ffe3096	2ad186de-fe90-4033-912c-8142c7615504
dee400c3-0b5f-4e48-869d-32f42ffe3096	fe89f676-d9ca-4f8d-acb7-faa283d11f25
dee400c3-0b5f-4e48-869d-32f42ffe3096	07eb4cdd-55dd-4b70-b5d7-42b84d1973ef
dee400c3-0b5f-4e48-869d-32f42ffe3096	3282dc40-3bea-43d1-878b-1853c5b198f7
dee400c3-0b5f-4e48-869d-32f42ffe3096	bb48f11b-1f2b-43d7-a144-603b71c919de
dee400c3-0b5f-4e48-869d-32f42ffe3096	bc9b986e-fabb-409b-aaa1-895459084a5e
dee400c3-0b5f-4e48-869d-32f42ffe3096	26248ce4-59d1-4c6f-bdfe-6b6dc755f72b
dee400c3-0b5f-4e48-869d-32f42ffe3096	b9569718-9414-4492-9d22-d77204674378
dee400c3-0b5f-4e48-869d-32f42ffe3096	1e1badd9-00fb-49d9-ad3c-f70c01ba6542
dee400c3-0b5f-4e48-869d-32f42ffe3096	1f953b20-5a27-4351-bd7a-52ca79924320
dee400c3-0b5f-4e48-869d-32f42ffe3096	ae444541-7181-44cb-9aa2-8839853c8d8b
dee400c3-0b5f-4e48-869d-32f42ffe3096	fc04db6f-68c2-4a01-8940-8f9c4a944934
dee400c3-0b5f-4e48-869d-32f42ffe3096	2d19416c-1b3b-4b12-b19a-a56582ebcd47
dee400c3-0b5f-4e48-869d-32f42ffe3096	352fddc7-0b5b-437c-8208-0fc04b084bba
dee400c3-0b5f-4e48-869d-32f42ffe3096	12ecc80b-eff3-40d6-85dc-83076fbce77d
dee400c3-0b5f-4e48-869d-32f42ffe3096	bf8b7198-20c3-458b-bcf9-9fa9324856d4
dee400c3-0b5f-4e48-869d-32f42ffe3096	6d48ded0-6060-454a-a9b3-103dbf0a8d0d
dee400c3-0b5f-4e48-869d-32f42ffe3096	6a27e0ae-e382-47e7-9c89-32ff878031a0
dee400c3-0b5f-4e48-869d-32f42ffe3096	d517c32a-3bf0-4bb4-a387-f6acdf0fc663
dee400c3-0b5f-4e48-869d-32f42ffe3096	0582dadf-0ed9-454e-8ac5-7a4b16867910
dee400c3-0b5f-4e48-869d-32f42ffe3096	261af01e-859a-4647-8a4d-00e8538539ec
dee400c3-0b5f-4e48-869d-32f42ffe3096	03f3e3b9-9e02-40e2-ae8f-451a3c83f69b
dee400c3-0b5f-4e48-869d-32f42ffe3096	44efb53f-0990-4fd9-bd58-84d40f261c29
dee400c3-0b5f-4e48-869d-32f42ffe3096	ae9fa924-2463-451c-93e1-387f6e7df572
dee400c3-0b5f-4e48-869d-32f42ffe3096	f348d7cd-1b87-411f-92f5-78c8a81357e9
dee400c3-0b5f-4e48-869d-32f42ffe3096	32b1b394-f782-4d23-ace6-91b7888bf406
dee400c3-0b5f-4e48-869d-32f42ffe3096	ecef59aa-ac81-4c29-a775-0206e0ea37dd
dee400c3-0b5f-4e48-869d-32f42ffe3096	7e79be3c-4eea-45e9-85c1-f7152b9d441c
dee400c3-0b5f-4e48-869d-32f42ffe3096	856a4d88-133c-4b2d-8634-82137b1f8929
dee400c3-0b5f-4e48-869d-32f42ffe3096	1f6ef74c-24bb-4fd2-b0ca-0677e09978dd
dee400c3-0b5f-4e48-869d-32f42ffe3096	8cdcf4d2-21ae-48b7-9fe3-31cb7dd5161d
dee400c3-0b5f-4e48-869d-32f42ffe3096	1fa7756f-2a72-4340-9165-5404ee1f0d12
dee400c3-0b5f-4e48-869d-32f42ffe3096	5a75634b-e90f-4940-bcf6-bfce319d1160
dee400c3-0b5f-4e48-869d-32f42ffe3096	115bb87f-a64f-413e-bf91-e41c8adca1ac
dee400c3-0b5f-4e48-869d-32f42ffe3096	7ba1674c-1b4f-4c87-b7a8-a92f0fbfa9a4
dee400c3-0b5f-4e48-869d-32f42ffe3096	a0a7b1ef-1b26-49a1-bb32-9570eab95ea6
dee400c3-0b5f-4e48-869d-32f42ffe3096	5c7054eb-4a9e-4426-a57e-45f6f4159ae3
dee400c3-0b5f-4e48-869d-32f42ffe3096	90097b39-33ae-48b8-a8da-7907e3f169bf
dee400c3-0b5f-4e48-869d-32f42ffe3096	42ab07bf-72ef-4349-a4f2-f075c5b9d89b
dee400c3-0b5f-4e48-869d-32f42ffe3096	d541cc76-ce57-4a17-8018-03c81c02bc78
dee400c3-0b5f-4e48-869d-32f42ffe3096	75ce8716-2b09-4b05-85e0-5fb519d7c92b
dee400c3-0b5f-4e48-869d-32f42ffe3096	d309c1ee-e768-40a0-b7a3-f9beb24e7bab
dee400c3-0b5f-4e48-869d-32f42ffe3096	d0e59e1b-60bd-4370-80a7-103fe3e0279f
dee400c3-0b5f-4e48-869d-32f42ffe3096	38894bf4-da50-4589-a905-ff501bb30172
dee400c3-0b5f-4e48-869d-32f42ffe3096	75028c6f-a264-4fff-bb81-d6b4a58bb897
dee400c3-0b5f-4e48-869d-32f42ffe3096	2795bcfa-d66b-4b5e-b40b-858e241bbbb2
dee400c3-0b5f-4e48-869d-32f42ffe3096	347b7e28-e31f-4fa0-b416-4f40da14a1bb
dee400c3-0b5f-4e48-869d-32f42ffe3096	1f1d1e2e-d748-4cc8-9edc-795d644af99c
dee400c3-0b5f-4e48-869d-32f42ffe3096	d4f4fa3c-87bf-449d-bb21-d1e5a72d92d5
dee400c3-0b5f-4e48-869d-32f42ffe3096	08a7d138-b591-40a6-a200-d6d7b1730dba
dee400c3-0b5f-4e48-869d-32f42ffe3096	723e1dac-159b-4409-9599-b9b85e6b2b16
dee400c3-0b5f-4e48-869d-32f42ffe3096	254b71a2-0f63-4cce-868d-c353d4b268b3
dee400c3-0b5f-4e48-869d-32f42ffe3096	ea0437cf-93a0-46c3-81bf-304c29810c89
dee400c3-0b5f-4e48-869d-32f42ffe3096	8c62410f-23b5-4b94-90cf-c96e3731b5ee
dee400c3-0b5f-4e48-869d-32f42ffe3096	c0770f3b-d633-4213-a464-661d9d0b8919
dee400c3-0b5f-4e48-869d-32f42ffe3096	e82d2564-9568-4f05-85f2-6ea5aef642c5
bcc2578e-0725-48f9-92c9-d02a43993be4	e7678a2a-fed2-4a3c-ac9a-d9135eaaae5f
bcc2578e-0725-48f9-92c9-d02a43993be4	75cd0b9c-99ba-4304-a841-fad3cf8e938f
bcc2578e-0725-48f9-92c9-d02a43993be4	432719c8-efad-4c98-8877-6bf5164e21ea
bcc2578e-0725-48f9-92c9-d02a43993be4	d9e657bc-12be-46ac-9210-2ca28ccb4174
bcc2578e-0725-48f9-92c9-d02a43993be4	c6a3682e-7dad-4491-b341-dc61c51b535f
bcc2578e-0725-48f9-92c9-d02a43993be4	54d55d13-34f5-4a35-9eaa-994ab44949b1
bcc2578e-0725-48f9-92c9-d02a43993be4	c40fdd11-af3b-48be-b9db-47f25f6bd9fa
bcc2578e-0725-48f9-92c9-d02a43993be4	2faa59f0-ee5e-4411-b59d-91f10e0098f6
bcc2578e-0725-48f9-92c9-d02a43993be4	479756f4-0099-463d-b512-e289d4570ef7
bcc2578e-0725-48f9-92c9-d02a43993be4	8ee0901e-29a1-43bb-8984-88db4ed81f75
bcc2578e-0725-48f9-92c9-d02a43993be4	6604406c-b9f6-48b6-a4cd-e90cee653eda
bcc2578e-0725-48f9-92c9-d02a43993be4	a87b2d35-cd30-4626-9c9a-43021d07b5d0
bcc2578e-0725-48f9-92c9-d02a43993be4	5c67f844-0727-4f66-9312-b5239bb0b472
bcc2578e-0725-48f9-92c9-d02a43993be4	0bfc03f1-6975-43b2-a4ca-4f7cf463d27d
bcc2578e-0725-48f9-92c9-d02a43993be4	3b281585-31ad-4a8d-9c84-d78c90ca9333
bcc2578e-0725-48f9-92c9-d02a43993be4	b411c850-d813-42c5-9d41-95914f669dee
bcc2578e-0725-48f9-92c9-d02a43993be4	1e1badd9-00fb-49d9-ad3c-f70c01ba6542
bcc2578e-0725-48f9-92c9-d02a43993be4	1f953b20-5a27-4351-bd7a-52ca79924320
bcc2578e-0725-48f9-92c9-d02a43993be4	ae444541-7181-44cb-9aa2-8839853c8d8b
bcc2578e-0725-48f9-92c9-d02a43993be4	fc04db6f-68c2-4a01-8940-8f9c4a944934
bcc2578e-0725-48f9-92c9-d02a43993be4	12ecc80b-eff3-40d6-85dc-83076fbce77d
bcc2578e-0725-48f9-92c9-d02a43993be4	d517c32a-3bf0-4bb4-a387-f6acdf0fc663
bcc2578e-0725-48f9-92c9-d02a43993be4	0582dadf-0ed9-454e-8ac5-7a4b16867910
bcc2578e-0725-48f9-92c9-d02a43993be4	261af01e-859a-4647-8a4d-00e8538539ec
bcc2578e-0725-48f9-92c9-d02a43993be4	03f3e3b9-9e02-40e2-ae8f-451a3c83f69b
bcc2578e-0725-48f9-92c9-d02a43993be4	7ba1674c-1b4f-4c87-b7a8-a92f0fbfa9a4
bcc2578e-0725-48f9-92c9-d02a43993be4	2ecfc51a-6031-4015-87de-2b16b076aa35
bcc2578e-0725-48f9-92c9-d02a43993be4	81198556-c309-468a-b01d-df2dccfe5afa
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	a87b2d35-cd30-4626-9c9a-43021d07b5d0
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	d517c32a-3bf0-4bb4-a387-f6acdf0fc663
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	3b281585-31ad-4a8d-9c84-d78c90ca9333
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	54d55d13-34f5-4a35-9eaa-994ab44949b1
3683891d-7774-4da8-a911-d99cca54b563	87206634-c21d-4882-abba-1b44a96f8389
dee400c3-0b5f-4e48-869d-32f42ffe3096	87206634-c21d-4882-abba-1b44a96f8389
bcc2578e-0725-48f9-92c9-d02a43993be4	87206634-c21d-4882-abba-1b44a96f8389
3683891d-7774-4da8-a911-d99cca54b563	0f3d016b-98d8-4026-aab8-e71d613b4e8b
dee400c3-0b5f-4e48-869d-32f42ffe3096	0f3d016b-98d8-4026-aab8-e71d613b4e8b
bcc2578e-0725-48f9-92c9-d02a43993be4	0f3d016b-98d8-4026-aab8-e71d613b4e8b
3683891d-7774-4da8-a911-d99cca54b563	faaf2edb-64dd-4dc0-9a93-ab6cd2aeaaf6
3683891d-7774-4da8-a911-d99cca54b563	2eba9c5f-8926-403a-88c5-44149db0ea45
3683891d-7774-4da8-a911-d99cca54b563	79c1183f-6130-492a-be0d-b40f973dac41
bcc2578e-0725-48f9-92c9-d02a43993be4	faaf2edb-64dd-4dc0-9a93-ab6cd2aeaaf6
bcc2578e-0725-48f9-92c9-d02a43993be4	2eba9c5f-8926-403a-88c5-44149db0ea45
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	faaf2edb-64dd-4dc0-9a93-ab6cd2aeaaf6
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	2eba9c5f-8926-403a-88c5-44149db0ea45
3f874866-ad21-4822-a537-5511e973d257	faaf2edb-64dd-4dc0-9a93-ab6cd2aeaaf6
3f874866-ad21-4822-a537-5511e973d257	2eba9c5f-8926-403a-88c5-44149db0ea45
3683891d-7774-4da8-a911-d99cca54b563	cf1be2d0-8d4a-4834-aba2-f876f0d94bb8
3683891d-7774-4da8-a911-d99cca54b563	ff162478-1310-49b4-8c73-c8e661798940
3683891d-7774-4da8-a911-d99cca54b563	651b264f-7c01-42cb-b352-36340acfb5f4
bcc2578e-0725-48f9-92c9-d02a43993be4	cf1be2d0-8d4a-4834-aba2-f876f0d94bb8
3f874866-ad21-4822-a537-5511e973d257	cf1be2d0-8d4a-4834-aba2-f876f0d94bb8
3683891d-7774-4da8-a911-d99cca54b563	da2cab0a-233d-43ea-a7c1-9a3d3973008d
3683891d-7774-4da8-a911-d99cca54b563	0b76b13f-5925-4432-a8fb-e720869e7754
3f874866-ad21-4822-a537-5511e973d257	06c4ab52-bbf4-42d3-b16f-c9078621d29b
3f874866-ad21-4822-a537-5511e973d257	5fea6920-8f98-4f4b-8626-1fdf37224dab
3683891d-7774-4da8-a911-d99cca54b563	e219a01d-602d-455a-9bad-42d2ab6797eb
dee400c3-0b5f-4e48-869d-32f42ffe3096	e219a01d-602d-455a-9bad-42d2ab6797eb
bcc2578e-0725-48f9-92c9-d02a43993be4	e219a01d-602d-455a-9bad-42d2ab6797eb
3683891d-7774-4da8-a911-d99cca54b563	02f20be0-1a33-4263-ade0-bfb44795d690
dee400c3-0b5f-4e48-869d-32f42ffe3096	02f20be0-1a33-4263-ade0-bfb44795d690
bcc2578e-0725-48f9-92c9-d02a43993be4	414526e0-45f4-4177-9bb3-cf7ce5d2e0cb
88fef395-7c9e-48d3-a8a3-681ad4a0e528	d533681c-1349-4bd5-ab32-edef804e8990
3683891d-7774-4da8-a911-d99cca54b563	d533681c-1349-4bd5-ab32-edef804e8990
dee400c3-0b5f-4e48-869d-32f42ffe3096	d533681c-1349-4bd5-ab32-edef804e8990
88fef395-7c9e-48d3-a8a3-681ad4a0e528	48f40b7c-e7c3-47d8-b7f9-9750cd356b34
88fef395-7c9e-48d3-a8a3-681ad4a0e528	23faf32f-a496-4208-801f-e2f2bf12c8ea
3683891d-7774-4da8-a911-d99cca54b563	23faf32f-a496-4208-801f-e2f2bf12c8ea
dee400c3-0b5f-4e48-869d-32f42ffe3096	23faf32f-a496-4208-801f-e2f2bf12c8ea
88fef395-7c9e-48d3-a8a3-681ad4a0e528	b7f6fe30-cee9-495f-a59f-191e39b9bd12
3683891d-7774-4da8-a911-d99cca54b563	b7f6fe30-cee9-495f-a59f-191e39b9bd12
dee400c3-0b5f-4e48-869d-32f42ffe3096	b7f6fe30-cee9-495f-a59f-191e39b9bd12
88fef395-7c9e-48d3-a8a3-681ad4a0e528	2a1f09aa-c194-4d66-bda1-20c051a8d22a
3683891d-7774-4da8-a911-d99cca54b563	2a1f09aa-c194-4d66-bda1-20c051a8d22a
88fef395-7c9e-48d3-a8a3-681ad4a0e528	3f14edf8-8563-43be-8e62-ada527086c3b
3683891d-7774-4da8-a911-d99cca54b563	3f14edf8-8563-43be-8e62-ada527086c3b
88fef395-7c9e-48d3-a8a3-681ad4a0e528	6a0cd19c-8519-4253-b65d-f6d545915cf3
3683891d-7774-4da8-a911-d99cca54b563	6a0cd19c-8519-4253-b65d-f6d545915cf3
88fef395-7c9e-48d3-a8a3-681ad4a0e528	41da7f4e-c4da-40c3-bbba-2d72187c387d
3683891d-7774-4da8-a911-d99cca54b563	41da7f4e-c4da-40c3-bbba-2d72187c387d
88fef395-7c9e-48d3-a8a3-681ad4a0e528	7aaeac1e-af33-4cbc-9b87-e3b1abd46751
3683891d-7774-4da8-a911-d99cca54b563	7aaeac1e-af33-4cbc-9b87-e3b1abd46751
88fef395-7c9e-48d3-a8a3-681ad4a0e528	342ffb01-eef2-49d4-8a40-5d1d7d075644
3683891d-7774-4da8-a911-d99cca54b563	342ffb01-eef2-49d4-8a40-5d1d7d075644
88fef395-7c9e-48d3-a8a3-681ad4a0e528	1f67433b-0317-4a75-996e-75f78d5392fe
3683891d-7774-4da8-a911-d99cca54b563	1f67433b-0317-4a75-996e-75f78d5392fe
88fef395-7c9e-48d3-a8a3-681ad4a0e528	96b932fc-9476-4627-97bb-7c92f064a81c
3683891d-7774-4da8-a911-d99cca54b563	96b932fc-9476-4627-97bb-7c92f064a81c
bcc2578e-0725-48f9-92c9-d02a43993be4	2a1f09aa-c194-4d66-bda1-20c051a8d22a
bcc2578e-0725-48f9-92c9-d02a43993be4	342ffb01-eef2-49d4-8a40-5d1d7d075644
bcc2578e-0725-48f9-92c9-d02a43993be4	96b932fc-9476-4627-97bb-7c92f064a81c
d9f3439a-4c15-4059-af57-8339087035ea	60ee9274-4b0e-4331-a670-7a7a9ae55191
dee400c3-0b5f-4e48-869d-32f42ffe3096	6b1f70a4-1d12-4491-91a6-66fd12be0c3d
dee400c3-0b5f-4e48-869d-32f42ffe3096	f6fc3630-33db-47ee-92fc-f93cafc40cb3
dee400c3-0b5f-4e48-869d-32f42ffe3096	52568c2a-3619-4d4e-96f3-d1ab29ddc099
dee400c3-0b5f-4e48-869d-32f42ffe3096	da2cab0a-233d-43ea-a7c1-9a3d3973008d
dee400c3-0b5f-4e48-869d-32f42ffe3096	0b76b13f-5925-4432-a8fb-e720869e7754
dee400c3-0b5f-4e48-869d-32f42ffe3096	ac2a0b3f-606b-4866-be8e-02a2e6577003
dee400c3-0b5f-4e48-869d-32f42ffe3096	b0790ed4-525e-4a84-8f91-9a09e019cf19
dee400c3-0b5f-4e48-869d-32f42ffe3096	5fea6920-8f98-4f4b-8626-1fdf37224dab
dee400c3-0b5f-4e48-869d-32f42ffe3096	57d8b55d-9162-4b26-ad51-87fc1b8e009a
dee400c3-0b5f-4e48-869d-32f42ffe3096	1384a771-b61a-4602-b296-193dd124c13d
dee400c3-0b5f-4e48-869d-32f42ffe3096	7264946f-064d-491c-b5a9-d4e5b3995684
dee400c3-0b5f-4e48-869d-32f42ffe3096	773f52bf-251f-4f3d-99b7-1eb5a7b93936
dee400c3-0b5f-4e48-869d-32f42ffe3096	1a6a1080-2a9b-47ea-8137-8d864930fca9
dee400c3-0b5f-4e48-869d-32f42ffe3096	584ebdb6-55dd-42a4-a7b4-9f5f3d379f0a
dee400c3-0b5f-4e48-869d-32f42ffe3096	18c1dfd2-2a77-4e9c-a642-db1496723d6e
dee400c3-0b5f-4e48-869d-32f42ffe3096	d15539b3-2f7b-4854-a214-b80293051c2c
dee400c3-0b5f-4e48-869d-32f42ffe3096	7c789b57-75ec-423b-ac4f-d461920982f5
dee400c3-0b5f-4e48-869d-32f42ffe3096	5c67f844-0727-4f66-9312-b5239bb0b472
dee400c3-0b5f-4e48-869d-32f42ffe3096	b411c850-d813-42c5-9d41-95914f669dee
dee400c3-0b5f-4e48-869d-32f42ffe3096	0bfc03f1-6975-43b2-a4ca-4f7cf463d27d
dee400c3-0b5f-4e48-869d-32f42ffe3096	190a3e9a-8f85-482d-af8f-da118c4fea78
d9f3439a-4c15-4059-af57-8339087035ea	faaf2edb-64dd-4dc0-9a93-ab6cd2aeaaf6
d9f3439a-4c15-4059-af57-8339087035ea	2eba9c5f-8926-403a-88c5-44149db0ea45
d9f3439a-4c15-4059-af57-8339087035ea	a5d0233c-68b1-4440-b898-258e4f8d1dc0
d9f3439a-4c15-4059-af57-8339087035ea	ed9a90cc-4275-42cd-ad58-7c2da467e8b7
d9f3439a-4c15-4059-af57-8339087035ea	eb25dc25-4c42-471c-808e-958cfb950207
d9f3439a-4c15-4059-af57-8339087035ea	6d903392-5c17-4938-90f0-dd09c26dce56
3683891d-7774-4da8-a911-d99cca54b563	58d96f34-3f8a-4fb2-82fe-df9169b41f30
bcc2578e-0725-48f9-92c9-d02a43993be4	58d96f34-3f8a-4fb2-82fe-df9169b41f30
d9f3439a-4c15-4059-af57-8339087035ea	ea6918ce-441a-4542-8bfe-39cf13037a9f
3f874866-ad21-4822-a537-5511e973d257	57d8b55d-9162-4b26-ad51-87fc1b8e009a
3f874866-ad21-4822-a537-5511e973d257	f126ba99-3bb5-4929-9b2d-0e982a105297
3f874866-ad21-4822-a537-5511e973d257	c5a91ac5-b09e-4629-902c-add64e2281b1
3f874866-ad21-4822-a537-5511e973d257	dd9a295d-0589-4510-9517-cbdf8b70dc89
3f874866-ad21-4822-a537-5511e973d257	ebfe7e97-dbd0-4281-9a9a-3934124d2662
3f874866-ad21-4822-a537-5511e973d257	d0146e1f-06aa-4b55-ad37-c9270763bd70
bcc2578e-0725-48f9-92c9-d02a43993be4	57d8b55d-9162-4b26-ad51-87fc1b8e009a
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	2faa59f0-ee5e-4411-b59d-91f10e0098f6
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	5c67f844-0727-4f66-9312-b5239bb0b472
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	b411c850-d813-42c5-9d41-95914f669dee
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	261af01e-859a-4647-8a4d-00e8538539ec
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	7ba1674c-1b4f-4c87-b7a8-a92f0fbfa9a4
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	40108c2d-fe0e-41c2-8324-21e377e3672e
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	479756f4-0099-463d-b512-e289d4570ef7
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	0bfc03f1-6975-43b2-a4ca-4f7cf463d27d
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	190a3e9a-8f85-482d-af8f-da118c4fea78
3f874866-ad21-4822-a537-5511e973d257	479756f4-0099-463d-b512-e289d4570ef7
3f874866-ad21-4822-a537-5511e973d257	0bfc03f1-6975-43b2-a4ca-4f7cf463d27d
3f874866-ad21-4822-a537-5511e973d257	190a3e9a-8f85-482d-af8f-da118c4fea78
3f874866-ad21-4822-a537-5511e973d257	a0a7b1ef-1b26-49a1-bb32-9570eab95ea6
3f874866-ad21-4822-a537-5511e973d257	2faa59f0-ee5e-4411-b59d-91f10e0098f6
3f874866-ad21-4822-a537-5511e973d257	5c67f844-0727-4f66-9312-b5239bb0b472
3f874866-ad21-4822-a537-5511e973d257	b411c850-d813-42c5-9d41-95914f669dee
3f874866-ad21-4822-a537-5511e973d257	04759619-0310-4075-9ccb-221569bca560
d9f3439a-4c15-4059-af57-8339087035ea	2faa59f0-ee5e-4411-b59d-91f10e0098f6
d9f3439a-4c15-4059-af57-8339087035ea	5c67f844-0727-4f66-9312-b5239bb0b472
d9f3439a-4c15-4059-af57-8339087035ea	b411c850-d813-42c5-9d41-95914f669dee
d9f3439a-4c15-4059-af57-8339087035ea	190a3e9a-8f85-482d-af8f-da118c4fea78
d9f3439a-4c15-4059-af57-8339087035ea	0bfc03f1-6975-43b2-a4ca-4f7cf463d27d
d9f3439a-4c15-4059-af57-8339087035ea	479756f4-0099-463d-b512-e289d4570ef7
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	2c796032-a738-4d13-a77b-ba869aa7a506
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	b596a43e-1260-4575-b6e0-13362ab70321
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	ce5bc54f-dcde-4196-a524-b22ed68a46e9
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	06c4ab52-bbf4-42d3-b16f-c9078621d29b
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	773f52bf-251f-4f3d-99b7-1eb5a7b93936
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	1a6a1080-2a9b-47ea-8137-8d864930fca9
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	f126ba99-3bb5-4929-9b2d-0e982a105297
db6aca28-82e3-40a2-8a6a-e6b9cee4a0c6	eb25dc25-4c42-471c-808e-958cfb950207
bcc2578e-0725-48f9-92c9-d02a43993be4	aca1e5e1-daf4-4d30-b0da-cb89dbc0b4ec
d9f3439a-4c15-4059-af57-8339087035ea	d34d09b1-0cd9-4300-acfc-65b36b540054
d9f3439a-4c15-4059-af57-8339087035ea	0a19916b-0a2e-4a5b-8f70-6bde1509603c
d9f3439a-4c15-4059-af57-8339087035ea	aed7b841-2a73-41ae-952d-7e15a626999c
d9f3439a-4c15-4059-af57-8339087035ea	52fb9ed3-bb0e-4c78-96c5-8a32a4ec119e
d9f3439a-4c15-4059-af57-8339087035ea	8fff6073-8e89-4ab8-98eb-c29138e03827
d9f3439a-4c15-4059-af57-8339087035ea	1848d29e-76d9-40ca-90dc-b501361de726
d9f3439a-4c15-4059-af57-8339087035ea	87206634-c21d-4882-abba-1b44a96f8389
d9f3439a-4c15-4059-af57-8339087035ea	0f3d016b-98d8-4026-aab8-e71d613b4e8b
d9f3439a-4c15-4059-af57-8339087035ea	f8e70d4d-dac2-4b99-a092-d84bbf47799b
d9f3439a-4c15-4059-af57-8339087035ea	9cb438a6-acd2-42e3-bcfe-e880dcccb202
d9f3439a-4c15-4059-af57-8339087035ea	9a6964ca-99f6-410c-9084-27da62f914a5
d9f3439a-4c15-4059-af57-8339087035ea	09c0bd8c-da86-4980-84c4-831f5faae479
d9f3439a-4c15-4059-af57-8339087035ea	6b1f70a4-1d12-4491-91a6-66fd12be0c3d
d9f3439a-4c15-4059-af57-8339087035ea	f6fc3630-33db-47ee-92fc-f93cafc40cb3
3683891d-7774-4da8-a911-d99cca54b563	880682ef-f4f6-4709-838f-58d668ad272d
3683891d-7774-4da8-a911-d99cca54b563	5a75a29f-5a4f-4d8e-806e-601c00a065a7
\.



--
-- Data for Name: settings; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.settings (id, key, value, branch_id, created_at, updated_at, created_by) FROM stdin;
0989e86c-af47-4fab-b722-069a4b4b268b	commission.mode	{"type": "flat", "basis": "net_sales"}	\N	2026-12-30 07:48:56.757679+03	2026-12-30 07:48:56.757679+03	\N
6dc86775-9507-4628-a868-ea9bce5dedc1	invoice.print	{"paper": "80mm"}	\N	2026-12-30 07:48:56.758235+03	2026-12-30 07:48:56.758235+03	\N
f27e7cb0-fdde-422f-a929-f6b5ca9cbfa9	sales.allow_credit	{"value": true}	\N	2026-12-30 07:48:56.758501+03	2026-12-30 07:48:56.758501+03	\N
b209d180-6157-40ab-b8c6-051f7221e803	inventory.allow_negative	{"value": false}	\N	2026-12-30 07:48:56.758708+03	2026-12-30 07:48:56.758708+03	\N
27538630-bc33-4622-a89e-20c8c891f4aa	inventory.lot_order	{"value": "fifo"}	\N	2026-12-30 07:48:56.75892+03	2026-12-30 07:48:56.75892+03	\N
de779aea-ae6e-4023-bc44-f5421d33a79a	hr.work_start	{"value": "09:00"}	\N	2026-12-30 07:48:56.759185+03	2026-12-30 07:48:56.759185+03	\N
8badcd2f-b702-4163-affc-27b8f91b0a33	hr.work_hours	{"value": 8}	\N	2026-12-30 07:48:56.759464+03	2026-12-30 07:48:56.759464+03	\N
0927eab1-6da4-410d-904d-c4f82be90fe7	tax.prices_include	{"value": true}	\N	2026-12-30 07:48:56.759709+03	2026-12-30 07:48:56.759709+03	\N
dc9dd236-c7e1-4ce8-b918-4d7c59ca8e57	inventory.color_main_red	30	\N	2026-12-30 07:48:56.759942+03	2026-12-30 07:48:56.759942+03	\N
6d667e11-bbe5-4c36-b9ac-b8d0fd68532b	inventory.color_main_yellow	50	\N	2026-12-30 07:48:56.760205+03	2026-12-30 07:48:56.760205+03	\N
4784db26-d6c0-4bde-ad13-67524a6938f7	inventory.color_branch_red	10	\N	2026-12-30 07:48:56.760602+03	2026-12-30 07:48:56.760602+03	\N
3a17cbc7-9d6c-4996-b8d2-bcc58599d70f	sod.large_sale_threshold	0	\N	2026-12-30 07:48:56.760971+03	2026-12-30 07:48:56.760971+03	\N
16c40f01-587d-4dea-bd9c-305b9ee6c107	sod.large_payment_threshold	0	\N	2026-12-30 07:48:56.761253+03	2026-12-30 07:48:56.761253+03	\N
3a80d502-499b-4797-b2ce-a3c64e4d7bfd	sod.large_purchase_threshold	0	\N	2026-12-30 07:48:56.761539+03	2026-12-30 07:48:56.761539+03	\N
528c6b62-712f-4d70-867a-87dbced75921	security.new_device_policy	{"value": "alert"}	\N	2026-12-30 07:48:56.761867+03	2026-12-30 07:48:56.761867+03	\N
755b09ec-9253-4aea-a733-a952a6c0a59b	pos.discount_percent	{"mode": "cap", "enabled": true, "percent": 100, "global_percent": 10}	\N	2026-12-30 07:48:56.762179+03	2026-12-30 07:48:56.762179+03	\N
693743b4-0a03-4a73-847f-fcbc542fba1b	security.idle_logout	{"enabled": true, "minutes": 5}	\N	2026-12-30 07:48:56.762443+03	2026-12-30 07:48:56.762443+03	\N
\.



--
-- Data for Name: sod_policies; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.sod_policies (key, label, kind, enabled, threshold, unit, approve_module, description, sort, updated_at, updated_by) FROM stdin;
stock_adjustment	تسوية مخزون	approval	f	50.000	amount	stock_adjustments	قيمة التسوية بالتكلفة	20	2026-12-20 23:21:00.560259+03	\N
same_request	من يطلب البضاعة لا يعتمد طلبه	same_user	f	0.000	none	\N	\N	110	2026-12-20 23:21:00.560259+03	\N
purchase	فاتورة شراء	approval	f	2000.000	amount	purchases	فاتورة الشراء فوق الحد تحتاج اعتماد شخص آخر قبل ترحيلها	10	2026-12-20 23:21:00.560259+03	\N
loss_damage	تالف / تستر	approval	f	20.000	amount	damaged	قيمة التالف أو التستر بالتكلفة	30	2026-12-20 23:21:00.560259+03	\N
loss_theft	مسروق / أخرى	approval	f	0.000	amount	damaged	المسروق والمفقود وغيره: كل حالة تحتاج اعتماداً (الحد 0)	31	2026-12-20 23:21:00.560259+03	\N
expense	مصروف	approval	f	50.000	amount	expenses	المصروف فوق الحد يحتاج اعتماداً	40	2026-12-20 23:21:00.560259+03	\N
voucher_payment	سند صرف	approval	f	200.000	amount	vouchers	سندات الصرف فقط (القبض لا يحتاج)	50	2026-12-20 23:21:00.560259+03	\N
supplier_bill	فاتورة مصروفات مورد	approval	f	500.000	amount	supplier_bills	\N	60	2026-12-20 23:21:00.560259+03	\N
fund_transfer	تحويل أموال بين الصناديق/البنوك	approval	f	1000.000	amount	fund_transfers	\N	70	2026-12-20 23:21:00.560259+03	\N
receiver_pays	من يستلم لا يدفع	same_user	f	0.000	none	\N	من سجّل فاتورة الشراء أو فاتورة المورد لا يصرف دفعتها	100	2026-12-20 23:21:00.560259+03	\N
same_transfer	من يصدر التحويل لا يستلمه	same_user	f	0.000	none	\N	\N	120	2026-12-20 23:21:00.560259+03	\N
same_count	من يُنشئ الجرد لا يعتمده	same_user	f	0.000	none	\N	\N	130	2026-12-20 23:21:00.560259+03	\N
same_payroll	من يُعِدّ الرواتب لا يعتمدها، ومن يعتمدها لا يصرفها	same_user	f	0.000	none	\N	\N	140	2026-12-20 23:21:00.560259+03	\N
same_po	من يُنشئ أمر الشراء لا يعتمده	same_user	f	0.000	none	\N	\N	150	2026-12-20 23:21:00.560259+03	\N
sale_large	مبلغ بيع كبير	limit	f	20.000	amount	\N	فاتورة البيع فوق هذا المبلغ لا يُنفذها إلا مدير النظام أو الإدارة الرئيسية أو المحاسب	210	2026-12-20 23:21:01.085971+03	\N
payment_large	دفعة مورد كبيرة	limit	f	0.000	amount	\N	دفعة المورد فوق هذا المبلغ لا يُنفذها إلا مدير النظام أو الإدارة الرئيسية أو المحاسب	220	2026-12-20 23:21:01.085971+03	\N
\.



--
-- Data for Name: tax_rates; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.tax_rates (id, name, rate, applies_to, is_active, created_at, updated_at, created_by) FROM stdin;
15015155-f95e-4757-bd40-f833b26d51e6	بدون ضريبة	0.000	both	t	2026-12-20 23:20:58.2639+03	2026-12-20 23:20:58.2639+03	\N
cdb4d8a5-fcc3-470f-bf9b-83d43597a6aa	ضريبة القيمة المضافة 5%	5.000	both	t	2026-12-20 23:21:00.713484+03	2026-12-20 23:21:00.713484+03	\N
\.



--
-- Data for Name: units; Type: TABLE DATA; Schema: public; Owner: -
--


COPY public.units (id, name, abbreviation, is_active, created_at, updated_at, created_by) FROM stdin;
24b638b5-b72b-4edb-a726-bfa8cfadcb71	مل	مل	t	2026-12-20 23:20:58.262374+03	2026-12-20 23:20:58.262374+03	\N
31c62980-9000-430e-92fc-0ef7780db808	جرام	جم	t	2026-12-20 23:20:58.262374+03	2026-12-20 23:20:58.262374+03	\N
9699698a-020b-4358-adbb-cce9013a12e5	حبة	حبة	t	2026-12-20 23:20:58.262374+03	2026-12-20 23:21:00.386441+03	\N
\.



--
-- PostgreSQL database dump complete
--


