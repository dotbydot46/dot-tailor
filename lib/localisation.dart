import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const translations = <String,List<String>>{

 'Search workers':['خیاط د نوم یا شمېرې له مخې ولټوئ','جستجوی خیاط با نام یا شماره'],
 'No matching workers':['خیاط ونه موندل شو','خیاطی پیدا نشد'],
 'Garment cards':['د جامو کارتونه','کارت‌های لباس'],
 'Same as card 1':['د لومړي کارت په څېر','مانند کارت اول'],
 'Custom details':['ځانګړي معلومات','جزئیات ویژه'],
 'Use card 1 details':['د لومړي کارت معلومات وکاروئ','از مشخصات کارت اول استفاده کنید'],
 'Previous cards':['مخکیني کارتونه','کارت‌های قبلی'],
 'Next cards':['راتلونکي کارتونه','کارت‌های بعدی'],
 'Password required':['پټنوم اړین دی','رمز لازم است'],
 'Set shop password':['د دوکان پټنوم وټاکئ','تعیین رمز دکان'],
 'Change shop password':['د دوکان پټنوم بدل کړئ','تغییر رمز دکان'],
 'Shop is unlocked':['دوکان بې پټنومه دی','دکان بدون رمز است'],
 'Lock shop':['دوکان قلف کړئ','قفل کردن دکان'],
 'Ongoing':['روان کارونه','کارهای جاری'],
 'Completed jobs':['بشپړ شوي کارونه','کارهای تکمیل‌شده'],
 'No jobs yet':['تر اوسه کار نشته','هنوز کاری نیست'],
 'Card':['کارت','کارت'],
 'Cards follow the first until edited.':['تر بدلون پورې ټول کارتونه د لومړي کارت په څېر دي.','تا زمان ویرایش، هر کارت مانند کارت اول است.'],
 'Measurements and design':['اندازې او ډیزاین','اندازه‌ها و طرح'],
 'Shop password':['د دوکان پټنوم','رمز دکان'],
 'Unlock shop':['دوکان پرانیزئ','باز کردن دکان'],
 'New password (10+ characters)':['نوی پټنوم (لږ تر لږه ۱۰ توري)','رمز تازه (حداقل ۱۰ نویسه)'],
 'Password saved':['پټنوم خوندي شو','رمز ذخیره شد'],
 'Keep this password safe. It only locks this PC and cannot be recovered.':['پټنوم خوندي وساتئ. یوازې په دې کمپیوټر کې دوکان بندوي او بېرته نه ترلاسه کېږي.','رمز را محفوظ نگه دارید. فقط دکان این کمپیوتر را قفل می‌کند و قابل بازیابی نیست.'],
 'Check your password and try again.':['پټنوم وګورئ او بیا هڅه وکړئ.','رمز را بررسی کنید و دوباره کوشش کنید.'],
 'Use 10 or more characters and match both passwords.':['لږ تر لږه ۱۰ توري وکاروئ او دواړه پټنومونه یو شان ولیکئ.','حداقل ۱۰ نویسه وارد کنید و هر دو رمز را یکسان بنویسید.'],
 'Duplicate order':['ورته نوی فرمایش','کاپی سفارش'],
 'Fabric colour':['د ټوکر رنګ','رنگ تکه'],
 'Adjust copied measurements':['کاپي شوې اندازې بدلې کړئ','تغییر اندازه‌های کاپی‌شده'],
 'Check the price and date. Payment and worker are cleared.':['بیه او نېټه وګورئ. پیسې او خیاط نه دي کاپي شوي.','قیمت و تاریخ را بررسی کنید. پرداخت و خیاط کاپی نشده‌اند.'],
 'In 3 days':['۳ ورځې وروسته','۳ روز بعد'],
 'Custom date':['بله نېټه','تاریخ دلخواه'],
 'Close shop':['دوکان بند کړئ','بستن دکان'],
 'Offline edition':['بې انټرنېټه نسخه','نسخهٔ آفلاین'],
 'No account or internet needed. Records stay on this PC. Save a backup to a separate drive.':['حساب او انټرنېټ ته اړتیا نشته. معلومات یوازې په دې کمپیوټر کې ساتل کېږي. یوه کاپي په جلا ډرایو کې خوندي کړئ.','نیازی به حساب یا انترنت نیست. اطلاعات تنها در این کمپیوتر می‌ماند. یک نسخهٔ پشتیبان در حافظهٔ جداگانه ذخیره کنید.'],
 'Offline':['اړیکه نشته','بدون اتصال'],
 'Connection timed out':['د اړیکې وخت پای ته ورسېد','مهلت اتصال پایان یافت'],
 'Last exported copy':['وروستۍ جلا خوندي شوې کاپي','آخرین نسخهٔ صادرشده'],
 'Save a backup copy':['یوه بله کاپي خوندي کړئ','یک نسخهٔ پشتیبان ذخیره کنید'],
 'Keep a weekly copy on a separate drive.':['هره اوونۍ یوه کاپي په جلا ډرایو کې وساتئ.','هر هفته یک نسخه را در حافظهٔ جداگانه نگه دارید.'],
 'Phone already registered':['دا شمېره مخکې ثبت شوې ده','این شماره قبلاً ثبت شده است'],
 'Another customer uses this number.':['بل مشتري هم دا شمېره کاروي.','مشتری دیگری از این شماره استفاده می‌کند.'],
 'Choose a customer or save a shared number.':['مشتري وټاکئ یا همدا شمېره د دواړو لپاره خوندي کړئ.','مشتری را انتخاب کنید یا شماره را برای هر دو ذخیره کنید.'],
 'Save anyway':['بیا هم خوندي کړئ','با آن هم ذخیره کنید'],
 'Edit delivery and payment':['د سپارلو نېټه او پیسې سمې کړئ','ویرایش تاریخ تحویل و پرداخت'],
 'Hip':['کوناټي','باسن'],
 'Knee':['زنګون','زانو'],
 'Inside leg':['د پښې دننۍ اوږدوالی','طول داخل پا'],
 'Portrait · 100%':['عمودي · ۱۰۰٪','عمودی · ۱۰۰٪'],
 'Landscape · 100%':['افقي · ۱۰۰٪','افقی · ۱۰۰٪'],
 'Outstanding balances':['پاتې پیسې','مانده حساب‌ها'],
 'Payment history':['د تادیاتو تاریخچه','تاریخچه پرداخت‌ها'],
 'Search customers':['مشتري د نوم یا شمېرې له مخې ولټوئ','جستجوی مشتری با نام یا شماره'],
 'Full balance':['ټولې پاتې پیسې','تمام مانده'],
 'Balance after payment':['له تادیې وروسته پاتې پیسې','مانده پس از پرداخت'],
 'Confirm payment':['تادیه تایید کړئ','تأیید پرداخت'],
 'Payment recorded':['تادیه ثبت شوه','پرداخت ثبت شد'],
 'Check payment history before retrying.':['له بیا هڅې مخکې د تادیاتو تاریخچه وګورئ.','پیش از تلاش دوباره تاریخچه پرداخت‌ها را ببینید.'],
 'This amount was recorded today. Confirm this is another payment.':['دا اندازه نن ثبت شوې ده. تایید کړئ چې دا بله تادیه ده.','این مبلغ امروز ثبت شده است. تأیید کنید که این پرداخت دیگری است.'],
 'Collected today':['نن ترلاسه شوې پیسې','دریافتی امروز'],
 'Shirt details':['د کمیس نورې اندازې','جزئیات پیراهن'],
 'Sleeve details':['د لستوڼي اندازې','جزئیات آستین'],
 'Trouser details':['د پرتوګ نورې اندازې','جزئیات تنبان'],
 'Edit order':['فرمایش سم کړئ','ویرایش سفارش'],
 'Cancel order':['فرمایش لغوه کړئ','لغو سفارش'],
 'Cancellation reason':['د لغوه کولو لامل','دلیل لغو'],
 'Change history':['د بدلونونو تاریخچه','تاریخچه تغییرات'],
 'Before change':['له بدلون مخکې','پیش از تغییر'],
 'After change':['له بدلون وروسته','پس از تغییر'],
 'Sync before editing this order.':['لومړی معلومات همغږي کړئ.','نخست اطلاعات را همگام کنید.'],
 'Could not confirm changes. Refresh before retrying.':['بدلونونه تایید نه شول. بیا هڅې مخکې پاڼه تازه کړئ.','تغییرات تأیید نشد. پیش از تلاش دوباره صفحه را تازه کنید.'],
 'Saved. Refresh to see the changes.':['ثبت شو. د بدلونونو لیدلو لپاره پاڼه تازه کړئ.','ذخیره شد. برای دیدن تغییرات صفحه را تازه کنید.'],
 'Price cannot be lower than payments received.':['بیه له ورکړل شویو پیسو کمه نه شي کېدای.','قیمت نمی‌تواند از مبلغ پرداخت شده کمتر باشد.'],
 'Change the worker deadline first.':['لومړی د خیاط وروستۍ نېټه بدله کړئ.','نخست مهلت خیاط را تغییر دهید.'],
 'This stops the job. Recorded payments stay on file. No refund is issued.':['کار درېږي. ثبت شوې پیسې ساتل کېږي او بېرته نه ورکول کېږي.','کار متوقف می‌شود. پرداخت‌ها ثبت می‌مانند و پولی پس داده نمی‌شود.'],
 'Save the order to keep this new version.':['د نوې نسخې د ساتلو لپاره فرمایش ثبت کړئ.','برای نگهداری نسخه جدید سفارش را ذخیره کنید.'],
 'Save measurements before continuing.':['لومړی اندازې ثبت کړئ.','ابتدا اندازه‌ها را ثبت کنید.'],
 'Use these measurements':['همدا اندازې وکاروئ','استفاده از این اندازه‌ها'],
 'No charge':['وړیا','رایگان'],
 'Last payment':['وروستۍ تادیه','آخرین پرداخت'],
 'Customer payments':['د مشتریانو تادیات','پرداخت‌های مشتریان'],
 'Partially paid':['یوه برخه ورکړل شوې','پرداخت قسمی'],
 'Unpaid':['پیسې نه دي ورکړل شوې','پرداخت نشده'],
 'Received in period':['په دې موده کې ترلاسه شوې پیسې','دریافتی در این دوره'],
 'Current balance':['اوسنۍ پاتې پیسې','مانده فعلی'],
 'Orders placed or paid during this period.':['په دې موده کې ثبت شوي یا تادیه شوي فرمایشونه.','سفارش‌هایی که در این دوره ثبت یا پرداخت شده‌اند.'],
 'Show more orders':['نور فرمایشونه وښایئ','نمایش سفارش‌های بیشتر'],
 'Print both':['دواړه چاپ کړئ','چاپ هر دو'],
 'Extra pages needed. Check the preview before printing.':['اضافي پاڼو ته اړتیا ده. له چاپ مخکې پاڼې وګورئ.','صفحات بیشتری لازم است. پیش از چاپ، پیش‌نمایش را بررسی کنید.'],
 'Enable offline access':['بې انټرنېټه کار فعال کړئ','فعال کردن دسترسی آفلاین'],
 'Save this shop on this Windows account. Use a trusted PC. Changes will sync when connected.':['دا دوکان په دې وینډوز حساب کې ساتل کېږي. باوري کمپیوټر وکاروئ. بدلونونه له انټرنېټ سره د نښلېدو پر مهال لېږل کېږي.','این دکان در این حساب ویندوز ذخیره می‌شود. از کمپیوتر مطمئن استفاده کنید. تغییرات پس از اتصال همگام می‌شود.'],
 'Could not download the shop. Check your connection and try again.':['د دوکان معلومات ترلاسه نه شول. انټرنېټ وګورئ او بیا هڅه وکړئ.','اطلاعات دکان دریافت نشد. اتصال را بررسی کنید و دوباره تلاش کنید.'],
 'Offline access enabled':['بې انټرنېټه کار فعال دی','دسترسی آفلاین فعال است'],
 'A cloud record changed. Your edits are saved on this PC. Back up before resolving.':['انلاین معلومات بدل شوي. ستاسو بدلونونه په دې کمپیوټر کې خوندي دي. لومړی بیک اپ واخلئ.','اطلاعات آنلاین تغییر کرده است. تغییرات شما در کمپیوتر محفوظ است. نخست نسخه پشتیبان بگیرید.'],
 'Use this shop on your phone. Temporary L- numbers change after sync.':['په موبایل کې همدا دوکان پرانیزئ. لنډمهالې شمېرې له همغږۍ وروسته بدلېږي.','همین دکان را در موبایل باز کنید. شماره‌های موقت پس از همگام‌سازی تغییر می‌کنند.'],
 'Restore a copy in the separate local shop to protect cloud records.':['د انلاین معلوماتو د ساتلو لپاره کاپي په جلا ځايي دوکان کې بېرته راوګرځوئ.','برای محافظت از اطلاعات آنلاین، نسخه را در دکان محلی جداگانه بازیابی کنید.'],
 'Backup & recovery':['بیک اپ او بېرته راګرځول','پشتیبان‌گیری و بازیابی'],
 'Encrypted local backups':['خوندي کوډ شوې ځایي کاپۍ','نسخه‌های محلی رمزگذاری‌شده'],
 'On opening and every 15 minutes after changes while the shop is open.':['د دوکان په پرانیستلو او د بدلون په صورت کې هرې ۱۵ دقیقې وروسته.','هنگام باز شدن دکان و هر ۱۵ دقیقه در صورت تغییر، تا وقتی دکان باز است.'],
 'Save to USB or folder':['په یو اېس بي یا پوښۍ کې خوندي کول','ذخیره در یو‌اس‌بی یا پوشه'],
 'Destination folder':['د ساتلو فولډر','پوشه مقصد'],
 'Select a drive or paste an existing folder path. Keep the recovery key separately.':['ډرایو وټاکئ یا د شته فولډر پته ولیکئ. د بېرته راګرځولو کیلي جلا وساتئ.','درایو را انتخاب کنید یا مسیر یک پوشه موجود را وارد کنید. کلید بازیابی را جداگانه نگه دارید.'],
 'Changes since last backup':['له وروستۍ کاپۍ وروسته بدلونونه شته','پس از آخرین پشتیبان تغییراتی ثبت شده است'],
 'Test recovery':['کاپي وازمویئ','آزمایش بازیابی'],
 'Recovery test passed':['کاپي په بریالیتوب وازمویل شوه','آزمایش بازیابی موفق بود'],
 'Your shop has not changed.':['ستاسې د دوکان معلومات نه دي بدل شوي.','اطلاعات دکان شما تغییر نکرده است.'],
 'Recovered records stay local. They will not sync automatically.':['بېرته راګرځول شوي معلومات په همدې کمپیوټر کې پاتې کېږي او په خپله نه همغږي کېږي.','اطلاعات بازیابی‌شده در این کمپیوتر می‌ماند و خودکار همگام نمی‌شود.'],
 'Restore as a local shop on this PC?':['په دې کمپیوټر کې یې د ځایي دوکان په توګه بېرته راګرځوئ؟','به عنوان دکان محلی در این کمپیوتر بازیابی شود؟'],
 'Last verified':['وروستی تایید','آخرین بررسی'],
 'Back up now':['اوس کاپي واخلئ','پشتیبان‌گیری اکنون'],
 'Open folder':['پوښۍ پرانیزئ','باز کردن پوشه'],
 'Recovery key':['د بېرته راګرځولو کیلي','کلید بازیابی'],
 'Store this key separately in a safe place. Anyone with the file and key can read all shop records.':['کیلي په جلا خوندي ځای کې وساتئ. څوک چې فایل او کیلي ولري د دوکان ټول معلومات لوستلی شي.','کلید را جداگانه در جای امن نگه دارید. هر کسی با فایل و کلید می‌تواند تمام اطلاعات دکان را بخواند.'],
 'Backup verified':['کاپي تایید شوه','نسخه پشتیبان تأیید شد'],
 'Backup failed':['کاپي جوړه نه شوه','پشتیبان‌گیری ناکام شد'],
 'Backup operation failed. Check the file, key and available space.':['عملیات ناکام شول. فایل، کیلي او خالي ځای وګورئ.','عملیات ناکام شد. فایل، کلید و فضای خالی را بررسی کنید.'],
 'Copy a backup to a separate drive. Keep the recovery key elsewhere.':['کاپي بل ډرایو ته ولېږدئ. کیلي جلا وساتئ.','نسخه را به درایو جداگانه انتقال دهید و کلید را جدا نگه دارید.'],
 'Backup history':['پخوانۍ کاپۍ','سابقه پشتیبان‌گیری'],
 'Open backup file':['د کاپۍ فایل پرانیزئ','باز کردن فایل پشتیبان'],
 'In File Explorer, right-click the backup and copy its path. Use the recovery key from the original PC.':['په فایل اکسپلورر کې پر کاپۍ ښی کلیک وکړئ او د فایل پته کاپي کړئ. د اصلي کمپیوټر کیلي وکاروئ.','در فایل اکسپلورر روی نسخه راست کلیک کنید و مسیر فایل را کاپی کنید. کلید کمپیوتر اصلی را وارد کنید.'],
 'Optional on this PC':['په دې کمپیوټر کې اختیاري ده','در این کمپیوتر اختیاری است'],
 'Review backup':['کاپي وګورئ','بررسی نسخه'],
 'Restore backup':['کاپي بېرته راګرځول','بازیابی نسخه'],
 'Stop sharing and wait for This PC only before restoring.':['شریکول بند کړئ او تر راګرځولو مخکې «یوازې دا کمپیوټر» ته انتظار وکړئ.','اشتراک‌گذاری را متوقف کنید و پیش از بازیابی منتظر «فقط این کمپیوتر» بمانید.'],
 'This replaces all local records. A safety copy will be saved first. Reopen the shop afterwards.':['ټول ځایي معلومات بدلېږي. لومړی یوه خوندي کاپي جوړېږي. وروسته دوکان بیا پرانیزئ.','تمام اطلاعات محلی جایگزین می‌شود. ابتدا یک نسخه احتیاطی ذخیره می‌شود. سپس دکان را دوباره باز کنید.'],
 'Payments':['ورکړې','پرداخت‌ها'],
 'Automatic':['اتومات','خودکار'],
 'Safety copy':['احتیاطي کاپي','نسخه احتیاطی'],
 'Manual':['لاسي','دستی'],
 'Order saved':['فرمایش خوندي شو','سفارش ذخیره شد'],
 'Print receipt':['رسید چاپ کړئ','چاپ رسید'],
 'Print production card':['د ګنډلو کارت چاپ کړئ','چاپ کارت خیاطی'],
 'Done':['پای','پایان'],
 'Order saved. Refresh Orders to print.':['فرمایش خوندي شو. د چاپ لپاره فرمایشونه تازه کړئ.','سفارش ذخیره شد. برای چاپ، سفارش‌ها را به‌روز کنید.'],
 'Open local shop':['ځايي دوکان پرانیزئ','باز کردن دکان محلی'],
 'Create local shop':['ځايي دوکان جوړ کړئ','ایجاد دکان محلی'],
 'This PC only':['یوازې دا کمپیوټر','فقط این کمپیوتر'],
 'A separate shop for this Windows account. Mobile view is optional.':['د دې وینډوز حساب لپاره جلا دوکان دی. په موبایل کې یې کتل اختیاري دي.','دکان جداگانه برای این حساب ویندوز. نمایش در موبایل اختیاری است.'],
 'Mobile view':['په موبایل کې لیدل','نمایش در موبایل'],
 'Desktop orders':['د کمپیوټر فرمایشونه','سفارش‌های کمپیوتر'],
 'Pending sync':['لېږلو ته په تمه','در انتظار همگام‌سازی'],
 'Syncing':['لېږل کېږي','در حال همگام‌سازی'],
 'Synced':['لېږل شوي','همگام شد'],
 'Sync conflict':['د معلوماتو توپیر','تداخل اطلاعات'],
 'Sign in to sync':['حساب ته ننوځئ','وارد حساب شوید'],
 'Enable mobile view':['په موبایل کې لیدل فعال کړئ','فعال کردن نمایش در موبایل'],
 'Stop sharing':['شریکول بند کړئ','توقف اشتراک‌گذاری'],
 'Removal pending':['لرې کولو ته په تمه','در انتظار حذف'],
 'Active orders':['روان فرمایشونه','سفارش‌های فعال'],
 'Last desktop update':['د کمپیوټر وروستی بدلون','آخرین تغییر کمپیوتر'],
 'Share active orders, names and deadlines with this account. Editing stays on this PC.':['روان فرمایشونه، نومونه او نېټې له دې حساب سره شریک کړئ. بدلون یوازې په دې کمپیوټر کې کېږي.','سفارش‌های فعال، نام‌ها و مهلت‌ها را با این حساب شریک کنید. ویرایش فقط در این کمپیوتر است.'],
 'Sign in with the same account on both devices, then open the local shop.':['په دواړو وسیلو کې یوه حساب ته ننوځئ، بیا ځايي دوکان پرانیزئ.','با یک حساب در هر دو دستگاه وارد شوید، سپس دکان محلی را باز کنید.'],
 'Another copy changed this view. Your local orders are safe.':['بلې نسخې دا لید بدل کړی. ځايي فرمایشونه مو خوندي دي.','نسخه دیگر این نمایش را تغییر داده است. سفارش‌های محلی محفوظ است.'],
 'Refresh failed. Showing last available data.':['تازه کول ناکام شول. وروستي شته معلومات ښودل کېږي.','به‌روزرسانی نشد. آخرین اطلاعات موجود نمایش داده می‌شود.'],
 'On the PC, open your local shop and select This PC only to enable mobile view.':['په کمپیوټر کې ځايي دوکان پرانیزئ او د موبایل لید لپاره «یوازې دا کمپیوټر» وټاکئ.','دکان محلی را در کمپیوتر باز کنید و برای نمایش در موبایل «فقط این کمپیوتر» را انتخاب کنید.'],
 'Cannot open the local shop. Close other copies of Dot Tailor and try again.':['ځايي دوکان نه پرانیستل کېږي. د Dot Tailor نورې کړکۍ وتړئ او بیا هڅه وکړئ.','دکان محلی باز نشد. پنجره‌های دیگر Dot Tailor را ببندید و دوباره تلاش کنید.'],
 'Open the confirmation email on this PC.':['د تایید برېښنالیک په همدې کمپیوټر کې پرانیزئ.','ایمیل تأیید را در همین کمپیوتر باز کنید.'],
 'Open the password reset email on this PC.':['د پټنوم بدلولو برېښنالیک په همدې کمپیوټر کې پرانیزئ.','ایمیل تغییر رمز را در همین کمپیوتر باز کنید.'],
 'Shop operator':['د دوکان چلوونکی','گرداننده دکان'],
 'Mark cutting complete':['پرېکول بشپړ شول','برش تکمیل شد'],
 'Awaiting worker':['خیاط ته د سپارلو په تمه','در انتظار واگذاری'],
 'With worker':['د خیاط سره','نزد خیاط'],
 'Worker deadline':['د خیاط وروستۍ نېټه','مهلت خیاط'],
 'Collection date':['د سپارلو نېټه','تاریخ تحویل'],
 'Worker overdue':['د خیاط ځنډېدلي کارونه','کارهای عقب‌افتاده خیاط'],
 'Order date':['د فرمایش نېټه','تاریخ سفارش'],
 'Credit':['اضافي ورکړه','اضافه پرداخت'],
 'Selected designs':['ټاکل شوي ډیزاینونه','طرح‌های انتخاب شده'],
 'Returned on':['د بېرته سپارلو نېټه','تاریخ برگشت کار'],
 'Checked by':['کتونکی','بررسی کننده'],
 'Please bring this receipt when collecting your order.':['مهرباني وکړئ د جامو اخیستلو پر مهال دا رسید راوړئ.','لطفاً هنگام گرفتن لباس این رسید را با خود بیاورید.'],
 'Worker sheet':['د خیاط کاري پاڼه','برگه کار خیاط'],
 'Customer receipt':['د مشتري رسید','رسید مشتری'],
 'Record return':['د خیاط کار ترلاسه شو','کار خیاط دریافت شد'],
 'Print or save PDF':['چاپ یا د پي ډي اېف په بڼه خوندي کول','چاپ یا ذخیره به شکل پی‌دی‌اف'],
 'Daily work list':['د ورځې کاري لست','فهرست کار روز'],
 'Change assignment':['سپارنه بدله کړئ','تغییر واگذاری'],
 'Work desk':['د کار مېز','میز کار'],
 'Print preview':['د چاپ مخکتنه','پیش‌نمایش چاپ'],
 'Paid':['ورکړل شوې پیسې','پرداخت شده'],
 'Last refreshed':['وروستی تازه کول','آخرین به‌روزرسانی'],
 'Collection is overdue. This changes only the worker deadline.':['د سپارلو نېټه تېره شوې ده. یوازې د خیاط مهلت بدلېږي.','تاریخ تحویل گذشته است. فقط مهلت خیاط تغییر می‌کند.'],
 'Select a deadline on or before collection.':['د سپارلو نېټه یا تر هغې مخکې نېټه وټاکئ.','مهلت را تا روز تحویل یا پیش از آن تعیین کنید.'],
 'Order changed. Refresh and try again.':['فرمایش بدل شوی. تازه یې کړئ او بیا هڅه وکړئ.','سفارش تغییر کرده است. تازه کنید و دوباره تلاش کنید.'],
 'Save measurements':['اندازې ثبت کړئ','ثبت اندازه‌ها'],
 'Order save failed':['فرمایش ثبت نه شو. بیا هڅه وکړئ.','سفارش ثبت نشد. دوباره تلاش کنید.'],
 'Orders completed':['بشپړ شوي فرمایشونه','سفارش‌های تکمیل‌شده'],
 'Returns in this period. Assigned and overdue show current work.':['بشپړ شوي کارونه د ټاکلې مودې دي. سپارل شوي او ځنډېدلي کارونه اوسنی حالت ښيي.','کارهای تکمیل‌شده در دورهٔ انتخابی و کارهای واگذارشده و معوق در حال حاضر.'],
 'Undated returns in all time only':['بې نېټې کارونه یوازې په ټوله موده کې','کارهای بدون تاریخ فقط در تمام دوره‌ها'],
 'Today':['نن','امروز'],
 'Tomorrow':['سبا','فردا'],
 'In 7 days':['۷ ورځې وروسته','۷ روز بعد'],
 'Paid in full':['ټولې پیسې ورکړل شوې','پرداخت کامل'],
 'No advance':['مخکې پیسې نه دي ورکړل شوې','بدون پیش‌پرداخت'],
 'Latest measurements':['وروستۍ اندازې','آخرین اندازه‌ها'],
 'Change measurements or design':['اندازې یا ډیزاین بدل کړئ','تغییر اندازه‌ها یا طرح'],
 'Increase quantity':['شمېر زیات کړئ','افزایش تعداد'],
 'Decrease quantity':['شمېر کم کړئ','کاهش تعداد'],
 'Due today':["نن سپارل کېږي","تحویل امروز"],
 'Open orders':["روان فرمایشونه","سفارش‌های باز"],
 'Work queue':["د نن کارونه","کارهای امروز"],
 'To contact':["اړیکه نیول","نیاز به تماس"],
 'Last 7 days':["۷ ورځې","۷ روز"],
 'Last 30 days':["۳۰ ورځې","۳۰ روز"],
 'All time':["ټوله موده","همهٔ دوره‌ها"],
 'Completed orders by employee':['د هر کارکوونکي بشپړ شوي فرمایشونه','سفارش‌های تکمیل‌شده هر کارمند'],
 'Based on orders placed in this period':['په دې موده کې ثبت شوي فرمایشونه','بر اساس سفارش‌های ثبت‌شده در این دوره'],
 'Multiple jobs':['څو دندې','چند کار'],
 'Discard unsaved changes?':['ناخوندي بدلونونه ړنګ کړئ؟','تغییرات ذخیره‌نشده حذف شوند؟'],
 'Keep editing':['سمون ته دوام ورکړئ','ادامه ویرایش'],
 'Discard':['ړنګول','حذف تغییرات'],
 'Enter an amount above zero up to the balance.':['له صفر څخه زیاته اندازه ولیکئ چې له پاتې پیسو زیاته نه وي.','مبلغی بیشتر از صفر و حداکثر برابر با مانده وارد کنید.'],
 'Enter a phone number':['د ټیلیفون شمېره ولیکئ','شماره تلفن را وارد کنید'],
 'Orders placed':["ثبت شوي فرمایشونه","سفارش‌های ثبت شده"],
 'Payment summary':["د پیسو لنډیز","خلاصهٔ پرداخت‌ها"],
 'Payments received':["ترلاسه شوې پیسې","مبالغ دریافتی"],
 'Order value':["د فرمایشونو ارزښت","ارزش سفارش‌ها"],
 'Still owed':["پاتې پیسې","ماندهٔ سفارش‌ها"],
 'Order value and balances cover orders placed in this period. Receipts use the payment date.':["ارزښت او پاتې پیسې د دې مودې د فرمایشونو دي. ترلاسه شوې پیسې د ورکړې د نېټې له مخې دي.","ارزش و مانده مربوط به سفارش‌های این دوره است. دریافتی‌ها بر اساس تاریخ پرداخت‌اند."],
 'Current status':["د فرمایشونو اوسنی حالت","وضعیت فعلی سفارش‌ها"],
 'Garments ordered':["ټولې جوړې","تعداد لباس‌ها"],
 'New employee':['نوی کارکوونکی','کارمند جدید'],
 'New orders':['نوي فرمایشونه','سفارش‌های جدید'],
 'Completed':['جوړه وګنډل شوه','دوخت تکمیل شد'],
 'Complete order':['جوړه وګنډل شوه','دوخت تکمیل شد'],
 'Awaiting collection':['د اخیستلو په تمه','در انتظار تحویل'],
 'Contact customer':['له مشتري سره اړیکه ونیسئ','با مشتری تماس بگیرید'],
 'Confirm contact manually':['کله چې مو مشتري خبر کړ، لاندې تڼۍ کېکاږئ.','پس از اطلاع دادن به مشتری، دکمهٔ زیر را بزنید.'],
 'Customer notified':['مشتري خبر شو','مشتری خبر شد'],
 'Mark delivered':['مشتري ته وسپارل شوه','به مشتری تحویل شد'],
 'Measurement save failed':['اندازې ثبت نه شوې، بیا هڅه وکړئ.','اندازه‌ها ثبت نشد. دوباره تلاش کنید.'],
 'New customer':['نوی مشتري','مشتری جدید'],
 'In production':['تر کار لاندې','در حال دوخت'],
 'Ready for pickup':['سپارلو ته چمتو','آمادهٔ تحویل'],
 'No open orders':['روان فرمایش نشته','سفارش فعال ندارد'],
 'Clear search':['لټون پاک کړئ','پاک کردن جستجو'],
 "New":["نوی","جدید"],"Assigned":["خیاط ته سپارل شوی","واگذار شده"],"Cutting":["پرېکول","برش"],"Stitching":["کمیس ګنډل","دوخت پیراهن"],"Trouser stitching":["پرتوګ ګنډل","دوخت تنبان"],"Finishing":["اوتو او بسته بندي","اتو و بسته‌بندی"],"Quality check":["د کیفیت کتنه","بررسی کیفیت"],"Ready":["جوړه وګنډل شوه","لباس آماده است"],"Delivered":["مشتري ته سپارل شوی","تحویل شده"],"Cancelled":["لغوه شوی","لغو شده"],"On hold":["ځنډول شوی","متوقف"],"Overdue":["له نېټې تېر","از موعد گذشته"],"Active":["روان کارونه","فعال"],"In progress":["تر کار لاندې","در حال انجام"],"All":["ټول","همه"],"Home":["کورپاڼه","خانه"],"Orders":["فرمایشونه","سفارش‌ها"],"Customers":["مشتریان","مشتریان"],"Team":["کارکوونکي","کارکنان"],"Reports":["راپورونه","گزارش‌ها"],"Customer":["مشتري","مشتری"],"Employee":["کارکوونکی","کارمند"],"Order":["فرمایش","سفارش"],"owner":["مالک","مالک"],"manager":["مدیر","مدیر"],"employee":["کارکوونکی","کارمند"],"Welcome to Dot Tailor":["ښه راغلاست!","خوش آمدید!"],"Your tailoring business, organised.":["خپل د خیاطۍ کاروبار منظم کړئ.","کار خیاطی خود را منظم کنید."],"Create your account":["خپل حساب جوړ کړئ","حساب خود را بسازید"],"Email address":["برېښنالیک","ایمیل"],"Password":["پټنوم","رمز عبور"],"Hide password":["پټنوم پټ کړئ","پنهان کردن رمز عبور"],"Show password":["پټنوم ښکاره کړئ","نمایش رمز عبور"],"Please wait…":["لږ تم شئ…","لطفاً منتظر بمانید…"],"Register":["نوم لیکنه","ثبت نام"],"Sign in":["ننوتل","ورود"],"Already registered? Sign in":["حساب لرئ؟ ننوځئ","حساب دارید؟ وارد شوید"],"Create an account":["نوی حساب جوړ کړئ","ایجاد حساب جدید"],"Enter a valid email and a password of at least 10 characters.":["سم برېښنالیک او لږ تر لږه د ۱۰ تورو پټنوم ولیکئ.","ایمیل معتبر و رمز عبور حداقل ۱۰ حرفی وارد کنید."],"Enter your email and password.":["خپل برېښنالیک او پټنوم ولیکئ.","ایمیل و رمز عبور خود را وارد کنید."],"If registration is accepted, check your email for a confirmation link, then return here to sign in.":["که نوم لیکنه ومنل شوه، په برېښنالیک کې د تایید لینک وګورئ او بیا دلته ننوځئ.","اگر ثبت نام پذیرفته شد، لینک تأیید را در ایمیل بررسی کنید و سپس وارد شوید."],"Unable to connect. Check your internet connection and try again.":["اړیکه ټینګه نه شوه. انټرنېټ وګورئ او بیا هڅه وکړئ.","اتصال برقرار نشد. اینترنت را بررسی کنید و دوباره تلاش کنید."],"Development pilot · Use fictional shop records only. Phone login and password recovery will be added after testing.":["ازمایښتي نسخه؛ تر بشپړې ارزونې مخکې له حساسو معلوماتو ډډه وکړئ.","نسخه آزمایشی؛ پیش از ارزیابی کامل از ثبت اطلاعات حساس خودداری کنید."],'Dot Tailor needs a dedicated Supabase URL and publishable key. See README setup instructions.':['Dot Tailor د سوپابېس ځانګړې پتې او عامه کیلي ته اړتیا لري. د نصب لارښود وګورئ.','Dot Tailor به نشانی اختصاصی سوپابیس و کلید عمومی نیاز دارد. راهنمای نصب را ببینید.'],"Join a shop":["له دوکان سره یوځای شئ","پیوستن به دکان"],"Create your shop":["خپل دوکان جوړ کړئ","دکان خود را بسازید"],"Invitation code":["د بلنې کوډ","کد دعوت"],"Shop name":["د دوکان نوم","نام دکان"],"Your name":["ستاسو نوم","نام شما"],"Currency":["پولي واحد","واحد پول"],"Measurement unit":["د اندازې واحد","واحد اندازه‌گیری"],"Your shops":["ستاسو دوکانونه","دکان‌های شما"],"Retry":["بیا هڅه","تلاش دوباره"],"Create shop":["دوکان جوړول","ایجاد دکان"],"Join with invitation":["په بلنه یوځای کېدل","پیوستن با دعوت"],"Required":["اړین دی","الزامی است"],"Cancel":["لغوه کول","لغو"],"Save":["خوندي کول","ذخیره"],"Unassigned":["چا ته نه دی سپارل شوی","واگذار نشده"],"Add customer":["مشتري ثبت کړئ","افزودن مشتری"],"Edit customer":["د مشتري معلومات سم کړئ","ویرایش مشتری"],"Full name":["بشپړ نوم","نام کامل"],"Phone (optional)":["ټیلیفون (اختیاري)","تلفن (اختیاری)"],"Notes":["یادښتونه","یادداشت‌ها"],"Perahan Tunban":["کمیس او پرتوګ","پیراهن و تنبان"],"Measurement history":["پخوانۍ ثبت شوې اندازې","تاریخچه اندازه‌ها"],"Order history":["د فرمایشونو تاریخچه","تاریخچه سفارش‌ها"],"Edit":["سمول","ویرایش"],"New measurements":["نوې اندازې","اندازه‌های جدید"],"Add employee":["کارکوونکی زیات کړئ","افزودن کارمند"],"Edit employee":["کارکوونکی سم کړئ","ویرایش کارمند"],"Name":["نوم","نام"],"Phone":["ټیلیفون","تلفن"],"Role":["دنده","نقش"],"Tailor":["خیاط","خیاط"],"Invitation · valid 24 hours":["بلنه · ۲۴ ساعته اعتبار لري","دعوت · اعتبار ۲۴ ساعت"],"Close":["بندول","بستن"],"No records available":["معلومات نشته","رکوردی موجود نیست"],"Select customer":["مشتري وټاکئ","مشتری را انتخاب کنید"],"No measurements":["اندازې نشته","بدون اندازه"],"Select measurement version":["ثبت شوې اندازې وټاکئ","نسخه اندازه‌ها را انتخاب کنید"],"Create order":["فرمایش جوړ کړئ","ایجاد سفارش"],"Garment":["جامې","لباس"],"Quantity":["شمېر","تعداد"],'Due date (YYYY-MM-DD)':['د سپارلو نېټه (کال-میاشت-ورځ)','تاریخ تحویل (سال-ماه-روز)'],"Total price":["ټوله بیه","قیمت کل"],"Advance payment":["پیشکي پیسې","پیش‌پرداخت"],"Fabric provider":["ټوکر د چا دی؟","تهیه‌کننده پارچه"],"Shop":["دوکان","دکان"],"Instructions":["لارښوونې","دستورالعمل‌ها"],"Multiple production jobs: this pilot shows a summary only.":["څو کاري دندې: په ازمایښتي نسخه کې یوازې لنډیز ښودل کېږي.","چند کار تولیدی: در نسخه آزمایشی فقط خلاصه نمایش داده می‌شود."],"Customer contact recorded":["له مشتري سره اړیکه ثبت شوه","تماس با مشتری ثبت شد"],"Assign":["سپارل","واگذاری"],"Payment":["د پیسو ورکړه","پرداخت"],"Record contact":["اړیکه ثبت کړئ","ثبت تماس"],"Return work":["کار بېرته وسپارئ","بازگرداندن کار"],"Approve quality":["کیفیت تایید کړئ","تأیید کیفیت"],"Select employee":["کارکوونکی وټاکئ","کارمند را انتخاب کنید"],"Assign employee (optional)":["کارکوونکی وټاکئ (اختیاري)","انتخاب کارمند (اختیاری)"],"Record payment":["د پیسو ورکړه ثبت کړئ","ثبت پرداخت"],"Amount":["مبلغ","مبلغ"],"Payment method":["د پیسو ورکولو طریقه","روش پرداخت"],"Cash":["نغدې","نقدی"],"Transfer":["بانکي لېږد","انتقال بانکی"],"Other":["نور","سایر"],"View all":["ټول وګورئ","مشاهده همه"],"No due date":["د سپارلو نېټه نشته","بدون تاریخ تحویل"],"Balance":["پاتې پیسې","مانده حساب"],"Payments received · all time":["تر اوسه ترلاسه شوې پیسې","پرداخت‌های دریافتی تا امروز"],"Outstanding balance":["پاتې پیسې","مانده بدهی"],"New order":["نوی فرمایش","سفارش جدید"],"My assigned jobs":["ماته سپارل شوي کارونه","کارهای واگذار شده به من"],"Manage your assigned production work":["خپل سپارل شوي کارونه تنظیم کړئ","کارهای واگذار شده را مدیریت کنید"],"Track garments from order to delivery":["له فرمایش څخه تر سپارلو پورې د جامو کار وڅارئ","لباس‌ها را از سفارش تا تحویل پیگیری کنید"],"Search orders":["فرمایشونه ولټوئ","جستجوی سفارش‌ها"],"No orders yet":["تر اوسه فرمایش نشته","هنوز سفارشی نیست"],"No matching orders":["فرمایش ونه موندل شو","سفارش مطابق یافت نشد"],"Assigned jobs will appear here.":["سپارل شوي کارونه به دلته ښکاره شي.","کارهای واگذار شده اینجا نمایش داده می‌شوند."],"Create your first order to start tracking work.":["د کار د تعقیب لپاره لومړی فرمایش جوړ کړئ.","برای پیگیری کار، نخستین سفارش را ایجاد کنید."],"Try another search or filter.":["بیا لټون وکړئ یا د کار حالت بدل کړئ.","جستجو یا فیلتر دیگری را امتحان کنید."],"Contact details, measurements and order history":["د اړیکې معلومات، اندازې او د فرمایشونو تاریخچه","اطلاعات تماس، اندازه‌ها و تاریخچه سفارش‌ها"],"Search name or phone number":["نوم یا د ټیلیفون شمېره ولټوئ","جستجوی نام یا شماره تلفن"],"Your customer list is empty":["تر اوسه مشتري نه دی ثبت شوی","فهرست مشتریان خالی است"],"No matching customers":["مشتري ونه موندل شو","مشتری مطابق یافت نشد"],"Save your first customer and their measurements.":["خپل لومړی مشتري او اندازې یې ثبت کړئ.","نخستین مشتری و اندازه‌هایش را ذخیره کنید."],"Try a different name or number.":["بل نوم یا شمېره وازمویئ.","نام یا شماره دیگری را امتحان کنید."],"Sample customer · fictional measurements":["ازمایښتي مشتري · خیالي اندازې","مشتری نمونه · اندازه‌های ساختگی"],"No phone recorded":["شمېره نه ده ثبت شوې","شماره ثبت نشده"],"Manage your employees and assigned work":["کارکوونکي او سپارل شوي کارونه تنظیم کړئ","کارکنان و کارهای واگذار شده را مدیریت کنید"],"No employees yet":["تر اوسه کارکوونکي نشته","هنوز کارمندی نیست"],"Add your first employee to assign tailoring jobs.":["د کار سپارلو لپاره لومړی کارکوونکی زیات کړئ.","برای واگذاری کار خیاطی، نخستین کارمند را اضافه کنید."],"Invite employee":["کارکوونکي ته بلنه","دعوت کارمند"],"An overview of your shop performance":["د دوکان د فعالیت لنډیز","نمای کلی عملکرد دکان"],"Production overview":["د ګنډلو چارو لنډیز","نمای کلی تولید"],"Orders by status":["فرمایشونه د کار له حالت سره سم","سفارش‌ها بر اساس وضعیت"],"Here is what is happening in your shop.":["د خپل دوکان روان حالت وګورئ.","وضعیت فعلی دکان خود را ببینید."],"Quick actions":["مهم کارونه","عملیات سریع"],"Recent orders":["وروستي فرمایشونه","سفارش‌های اخیر"],"Your recent tailoring orders will appear here.":["وروستي فرمایشونه به دلته ښکاره شي.","سفارش‌های اخیر خیاطی اینجا نمایش داده می‌شوند."],"Refresh":["تازه کول","تازه‌سازی"],"Feedback":["نظرونه","بازخورد"],"Tell us what could be improved":["راته ووایئ چې څه ښه کړو","بگویید چه چیزی بهتر شود"],"Switch shop":["دوکان بدل کړئ","تغییر دکان"],"Sign out":["وتل","خروج"],"Language":["ژبه","زبان"],"Hello":["سلام","سلام"],"Status":["حالت","وضعیت"],"Due":["د سپارلو نېټه","موعد تحویل"],"Total":["ټول مبلغ","مجموع"],"Measurements":["اندازې","اندازه‌ها"],"Move to":["بل پړاو","انتقال به"],"records":["معلومات","رکوردها"],"record":["معلومات","رکورد"],"customers":["مشتریان","مشتریان"],"active jobs":["روان کارونه","کارهای فعال"],"Managed by shop":["دوکان یې اداره کوي","مدیریت توسط دکان"],"Connected account":["تړلی حساب","حساب متصل"],"Measurement studio":["د اندازو برخه","بخش اندازه‌گیری"],"Save new measurement version":["نوې اندازې خوندي کړئ","ذخیره نسخه جدید اندازه‌ها"],"Use a positive number":["مثبت عدد ولیکئ","عدد مثبت وارد کنید"],"Check measurements in both garment tabs":["د دواړو جامو اندازې وګورئ","اندازه‌های هر دو بخش لباس را بررسی کنید"],"Enter garment and at least one measurement":["د جامو نوم او لږ تر لږه یوه اندازه ولیکئ","نام لباس و حداقل یک اندازه وارد کنید"],"Unit":["واحد","واحد"],"Keep the same measurement method for repeat orders.":["د راتلونکو فرمایشونو لپاره د اندازې هماغه طریقه وساتئ.","برای سفارش‌های تکراری همان روش اندازه‌گیری را حفظ کنید."],"Previous / custom measurements (preserved)":["پخوانۍ او ځانګړې اندازې (خوندي شوې)","اندازه‌های قبلی و سفارشی (حفظ شده)"],"Notes / measurement method":["یادښتونه / د اندازې طریقه","یادداشت‌ها / روش اندازه‌گیری"],"Diagram is schematic. Confirm flat width versus circumference with your tailor before cutting fabric.":["انځور یوازې لارښود دی. د ټوکر له پرېکولو مخکې له خیاط سره پلنوالی او چاپېره اندازه تایید کړئ.","تصویر راهنما است. پیش از برش پارچه، عرض تخت و اندازه دور را با خیاط تأیید کنید."],"in":["انچ","انچ"],"cm":["سانتي متر","سانتی‌متر"],"Kameez":["کمیس","پیراهن"],"Partoog":["پرتوګ","تنبان"],"Quantity must be between 1 and 1000.":["شمېر باید له ۱ څخه تر ۱۰۰۰ پورې وي.","تعداد باید بین ۱ تا ۱۰۰۰ باشد."],"Enter valid non-negative amounts.":["سمې غیر منفي پیسې ولیکئ.","مبالغ معتبر و غیرمنفی وارد کنید."],"Advance cannot exceed total price.":["مخکینۍ ورکړه تر ټولې بیې زیاته نشي کېدای.","پیش‌پرداخت نباید از قیمت کل بیشتر باشد."],"Garment and measurements":["جامې او اندازې","لباس و اندازه‌ها"],"Delivery and payment":["د جامو سپارل او د پیسو ورکړه","تحویل و پرداخت"],"Review order":["فرمایش وګورئ","بررسی سفارش"],"Measurements attached":["اندازې ورسره ثبت شوې دي","اندازه‌ها پیوست شده‌اند"],"Back":["شاته","بازگشت"],"Next":["بل","بعدی"],"Production progress":["د کار حالت","پیشرفت تولید"],"Quick measurement card":["د اندازو کارت","کارت اندازه‌ها"],"Fractions accepted: 12½ or 12 1/2":["کسري اندازې: 12½ یا 12 1/2","اندازه کسری: 12½ یا 12 1/2"],"Advanced measurements":["نورې اندازې","اندازه‌های بیشتر"],"Settings":["تنظیمات","تنظیمات"],"Appearance":["بڼه","ظاهر"],"System default":["د موبایل له مخې","مطابق دستگاه"],"Light":["روښانه","روشن"],"Dark":["تیاره","تاریک"],"Shop details":["د دوکان معلومات","اطلاعات دکان"],"Account":["حساب","حساب"],"App language":["ژبه","زبان برنامه"],"Default measurement unit":["د اندازو واحد","واحد پیش‌فرض اندازه‌ها"],"Edit shop details":["د دوکان معلومات سم کړئ","ویرایش اطلاعات دکان"],"Existing measurements keep their recorded units.":["پخوانۍ اندازې په خپل ثبت شوي واحد پاتې کېږي.","اندازه‌های قبلی واحد ثبت‌شده خود را حفظ می‌کنند."],"Version":["نسخه","نسخه"],"About Dot Tailor":["د Dot Tailor په اړه","درباره Dot Tailor"],'A project by Dot Academy':['د Dot Academy یوه پروژه','پروژه‌ای از Dot Academy'],"Something went wrong. Please try again.":["ستونزه پېښه شوه. مهرباني وکړئ بیا هڅه وکړئ.","مشکلی پیش آمد. لطفاً دوباره تلاش کنید."],"Invalid login credentials":["برېښنالیک یا پټنوم ناسم دی.","ایمیل یا رمز عبور نادرست است."],"Email not confirmed":["برېښنالیک لا نه دی تایید شوی.","ایمیل هنوز تأیید نشده است."],"Not authorized":["تاسو د دې کار اجازه نه لرئ.","شما اجازه انجام این کار را ندارید."],"Customer unavailable":["مشتري د لاسرسي وړ نه دی.","مشتری در دسترس نیست."],"Employee unavailable":["کارکوونکی د لاسرسي وړ نه دی.","کارمند در دسترس نیست."],"Invalid measurement":["اندازه ناسمه ده.","اندازه نامعتبر است."],"Invalid order details":["د فرمایش معلومات ناسم دي.","اطلاعات سفارش نامعتبر است."],"Shop settings saved":["د دوکان تنظیمات خوندي شول.","تنظیمات دکان ذخیره شد."],"About":["په اړه","درباره"],"Sign out of this account?":["له دې حساب څخه ووځئ؟","از این حساب خارج شوید؟"],"Your records are stored online.":["ستاسو معلومات آنلاین خوندي کېږي.","اطلاعات شما آنلاین ذخیره می‌شوند."],"Technical details":["تخنیکي معلومات","جزئیات فنی"],"Check all measurements before saving.":["له خوندي کولو مخکې ټولې اندازې وګورئ.","پیش از ذخیره تمام اندازه‌ها را بررسی کنید."],"Settings saved on this device":["دا تنظیمات په دې موبایل کې خوندي کېږي.","این تنظیمات در این دستگاه ذخیره می‌شوند."],"Forgot password?":["پټنوم مو هېر شوی؟","رمز عبور را فراموش کرده‌اید؟"],"Confirm your email":["خپل برېښنالیک تایید کړئ","ایمیل خود را تأیید کنید"],"Verify recovery code":["د بېرته ترلاسه کولو کوډ تایید کړئ","کد بازیابی را تأیید کنید"],"Set new password":["نوی پټنوم جوړ کړئ","رمز عبور جدید تعیین کنید"],"Verify code":["کوډ تایید کړئ","تأیید کد"],"Send recovery code":["د پټنوم بدلولو کوډ ولېږئ","ارسال کد بازیابی"],"Save password":["پټنوم خوندي کړئ","ذخیره رمز عبور"],"Enter a valid email address.":["سم برېښنالیک ولیکئ.","ایمیل معتبر وارد کنید."],"Enter your name.":["خپل نوم ولیکئ.","نام خود را وارد کنید."],"Use at least 8 characters for your password.":["پټنوم باید لږ تر لږه ۸ توري ولري.","رمز عبور باید حداقل ۸ کاراکتر داشته باشد."],"Passwords do not match.":["دواړه پټنومونه سره یو شان نه دي.","رمزهای عبور یکسان نیستند."],"Enter the code from your email.":["هغه کوډ ولیکئ چې برېښنالیک ته مو راغلی دی.","کدی را که به ایمیل شما آمده وارد کنید."],"Please wait 60 seconds before requesting another code.":["د بل کوډ غوښتلو لپاره ۶۰ ثانیې صبر وکړئ.","برای درخواست کد دیگر ۶۰ ثانیه صبر کنید."],"Check your email for a verification code.":["د تایید کوډ لپاره خپل برېښنالیک وګورئ.","ایمیل خود را برای کد تأیید بررسی کنید."],"If the account exists, a recovery code has been sent.":["که حساب موجود وي، د پټنوم بدلولو کوډ مو برېښنالیک ته لېږل شوی دی.","اگر حساب موجود باشد، کد بازیابی ارسال شده است."],"Password updated. Sign in with your new password.":["پټنوم بدل شو. په نوي پټنوم خپل حساب ته ننوځئ.","رمز عبور تغییر کرد. با رمز جدید وارد شوید."],"If the account exists, a new code has been sent.":["که حساب موجود وي، نوی کوډ مو برېښنالیک ته لېږل شوی دی.","اگر حساب موجود باشد، کد جدید ارسال شده است."],"Choose a new password.":["خپل نوی پټنوم وټاکئ.","رمز عبور جدید خود را انتخاب کنید."],"Confirm password":["پټنوم بیا ولیکئ","تکرار رمز عبور"],"Email verification code":["د برېښنالیک د تایید کوډ","کد تأیید ایمیل"],"Back to sign in":["بېرته ننوتلو ته","بازگشت به ورود"],"Resend code":["کوډ بیا ولېږئ","ارسال دوباره کد"],"Invalid or expired code":["کوډ ناسم دی یا یې وخت تېر شوی. نوی کوډ وغواړئ.","کد نامعتبر یا منقضی شده است. کد جدید درخواست کنید."],"Too many requests":["ډېرې غوښتنې شوې دي. لږ وروسته بیا هڅه وکړئ.","درخواست‌های زیادی ارسال شده است. کمی بعد تلاش کنید."],"Sign in to your account":["خپل حساب ته ننوځئ","وارد حساب خود شوید"],"Check your email":["خپل برېښنالیک وګورئ","ایمیل خود را بررسی کنید"],"Send reset link":["د پټنوم بدلولو لینک ولېږئ","ارسال لینک تغییر رمز عبور"],"Resend email":["برېښنالیک بیا ولېږئ","ارسال دوباره ایمیل"],"Open the confirmation link on this Android phone, then return to sign in.":["د تایید لینک په همدې موبایل کې پرانیزئ، بیا خپل حساب ته ننوځئ.","لینک تأیید را در همین گوشی باز کنید و سپس وارد حساب شوید."],"Open the confirmation link in your email.":["په برېښنالیک کې د تایید لینک پرانیزئ.","لینک تأیید را در ایمیل باز کنید."],"Open the reset link on this Android phone to choose a new password.":["د نوي پټنوم جوړولو لپاره لینک په همدې موبایل کې پرانیزئ.","برای تعیین رمز عبور جدید، لینک را در همین گوشی باز کنید."],"If the account exists, a password reset link has been sent.":["که حساب موجود وي، د پټنوم بدلولو لینک درلېږل شوی دی.","اگر حساب موجود باشد، لینک تغییر رمز عبور ارسال شده است."],"If the account exists, a new link has been sent.":["که حساب موجود وي، نوی لینک درلېږل شوی دی.","اگر حساب موجود باشد، لینک جدید ارسال شده است."],"Please wait 60 seconds before requesting another link.":["د بل لینک غوښتلو لپاره ۶۰ ثانیې صبر وکړئ.","برای درخواست لینک دیگر ۶۰ ثانیه صبر کنید."],"Unable to open the email link. Request a new link.":["لینک پرانیستل نه شو. نوی لینک وغواړئ.","لینک باز نشد. لینک جدید درخواست کنید."],"Return to sign in after confirming your email.":["د برېښنالیک له تایید وروسته خپل حساب ته ننوځئ.","پس از تأیید ایمیل وارد حساب شوید."]};
String translate(String lang,String key){
 final row=translations[key];
 if(row==null||lang=='en')return key;
 return row[lang=='ps'?0:1];
}
final appLanguage=ValueNotifier<String>('ps');
final appTheme=ValueNotifier<ThemeMode>(ThemeMode.system);
final _preferences=SharedPreferencesAsync();
Future<void> loadLanguage() async {
 try {final saved=await _preferences.getString('dot_tailor_language');if(['ps','fa','en'].contains(saved))appLanguage.value=saved!;} catch (_) { /* Keep default if local storage is unavailable. */ }
 try {final saved=await _preferences.getString('dot_tailor_theme');appTheme.value=ThemeMode.values.firstWhere((m)=>m.name==saved,orElse:()=>ThemeMode.system);} catch (_) { /* Keep system theme. */ }
}
Future<void> setLanguage(String value) async {
 if(!['ps','fa','en'].contains(value))return;
 appLanguage.value=value;
 try {await _preferences.setString('dot_tailor_language',value);} catch (_) { /* Language remains usable for the session. */ }
}
Future<void> setAppTheme(ThemeMode mode) async {
 appTheme.value=mode;
 try {await _preferences.setString('dot_tailor_theme',mode.name);} catch (_) { /* Session theme still works. */ }
}
String localError(String lang,String raw){
 final message=raw.toLowerCase();
 if(message.contains('expired')||message.contains('invalid otp')||message.contains('token is invalid'))return translate(lang,'Invalid or expired code');
 if(message.contains('rate limit')||message.contains('too many requests')||message.contains('security purposes'))return translate(lang,'Too many requests');
 if(lang=='en')return raw;
 for(final key in ['Invalid login credentials','Email not confirmed','Not authorized','Customer unavailable','Employee unavailable','Invalid measurement','Invalid order details']){
   if(raw.toLowerCase().contains(key.toLowerCase()))return translate(lang,key);
 }
 return translate(lang,'Something went wrong. Please try again.');
}
class LanguageScope extends InheritedWidget {
 final String language;
 const LanguageScope({super.key,required this.language,required super.child});
 static String of(BuildContext context)=>context.dependOnInheritedWidgetOfExactType<LanguageScope>()?.language??'en';
 @override bool updateShouldNotify(LanguageScope oldWidget)=>oldWidget.language!=language;
}
String tr(BuildContext context,String key)=>translate(LanguageScope.of(context),key);
class Tr extends StatelessWidget {
 final String data;
 final TextStyle? style;
 final int? maxLines;
 final TextOverflow? overflow;
 final TextAlign? textAlign;
 const Tr(this.data,{super.key,this.style,this.maxLines,this.overflow,this.textAlign});
 @override Widget build(BuildContext context)=>Text(tr(context,data),style:style,maxLines:maxLines,overflow:overflow,textAlign:textAlign);
}
class LanguageMenu extends StatelessWidget {
 const LanguageMenu({super.key});
 @override Widget build(BuildContext context)=>PopupMenuButton<String>(
 tooltip:tr(context,'Language'),icon:const Icon(Icons.language),initialValue:LanguageScope.of(context),
 onSelected:(value)=>setLanguage(value),itemBuilder:(_)=>const [
 PopupMenuItem(value:'ps',child:Text('پښتو')),
 PopupMenuItem(value:'fa',child:Text('دری')),
 PopupMenuItem(value:'en',child:Text('English')),
 ]);
}
