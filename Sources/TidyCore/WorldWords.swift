import Foundation

// TidyCore/WorldWords.swift — the words that give a file away in fifteen scripts
// Reconstructed from the binary's outlined constant arrays (scripts/gen_worldwords.py).

public enum WorldWords {

    /// Words that point at one kind of document, in the languages a paper can be in.
    public struct Words {
        public var settling: [String]
        public var pointing: [String]
        public var headings: [String]
    }

    /// For each kind of paper: the words that settle what it is, the words that
    /// point at it, and the headings it travels under.
    public static let signs: [FileCategory: Words] = [
        .invoice: Words(
            settling: [
                "Rechnungsnummer", "Rechnungsnr", "Rechnungsdatum", "Rechnungsbetrag", "Rechnungsempfänger", "Zahlbar bis", "Zu zahlender Betrag",
                "Fälliger Betrag", "Stromrechnung", "Gasrechnung", "Wasserrechnung", "Telefonrechnung", "Handyrechnung", "Jahresabrechnung",
                "Nebenkostenabrechnung", "Numéro de facture", "N° de facture", "Facture n°", "Date de facture", "Montant à payer", "Montant dû",
                "Net à payer", "À payer avant le", "Facturé à", "Facture d'électricité", "Número de factura", "N.º de factura", "Fecha de factura",
                "Importe a pagar", "Total a pagar", "Facturar a", "Pagar antes del", "Factura de electricidad", "Numero fattura", "Fattura n",
                "Data fattura", "Importo da pagare", "Totale da pagare", "Da pagare entro", "Intestata a", "Bolletta della luce", "Bolletta del gas",
                "Número da fatura", "Fatura n", "Nota fiscal", "Valor a pagar", "Total a pagar", "Pagar até", "Conta de luz",
                "Fatura de energia", "Factuurnummer", "Factuurdatum", "Te betalen", "Totaal te betalen", "Te betalen voor", "Energierekening",
                "請求書番号", "ご請求金額", "請求金額", "お支払期限", "支払期限", "請求先", "電気料金",
                "发票号码", "發票號碼", "开票日期", "应付金额", "付款期限", "电费账单", "电费",
                "청구서 번호", "청구 금액", "납부기한", "납부 기한", "세금계산서", "전기요금", "Счет на оплату",
                "Счёт на оплату", "Счет-фактура", "Сумма к оплате", "К оплате", "Оплатить до", "Номер счета", "Номер счёта",
                "رقم الفاتورة", "فاتورة ضريبية", "المبلغ المستحق", "تاريخ الاستحقاق", "فاتورة الكهرباء", "Fatura no", "Fatura tarihi",
                "Ödenecek tutar", "Son ödeme tarihi", "Elektrik faturası", "Nomor faktur", "Faktur pajak", "Jumlah tagihan", "Total tagihan",
                "Jatuh tempo", "Tagihan listrik", "बिल संख्या", "भुगतान की अंतिम तिथि"
            ],
            pointing: [
                "Rechnung", "Facture", "Factura", "Fattura", "Fatura", "Factuur", "Faktur",
                "Tagihan", "Счет", "Счёт", "Bolletta", "MwSt", "USt-IdNr", "Fällig am",
                "Échéance", "Vencimiento", "Scadenza", "Vervaldatum", "請求書", "发票", "發票",
                "청구서", "فاتورة", "Kundennummer", "Numéro client", "Número de cliente", "Codice cliente", "Klantnummer",
                "お客様番号", "客户编号", "고객번호", "Номер клиента"
            ],
            headings: [
                "Rechnung", "Facture", "Factura", "Fattura", "Fatura", "Factuur", "Faktur",
                "Tagihan", "Счет", "Счёт", "Счет-фактура", "Bolletta", "請求書", "发票",
                "發票", "청구서", "فاتورة"
            ]
        ),
        .receipt: Words(
            settling: [
                "Kassenbon", "Kassenzettel", "Quittung", "Zahlungsbeleg", "Vielen Dank für Ihren Einkauf", "Bezahlt mit Karte", "Bezahlt mit",
                "Ticket de caisse", "Merci de votre visite", "Merci pour votre achat", "Payé par carte", "Montant payé", "Ticket de compra", "Factura simplificada",
                "Gracias por su compra", "Gracias por su visita", "Pagado con tarjeta", "Importe pagado", "Scontrino", "Scontrino fiscale", "Documento commerciale",
                "Ricevuta", "Grazie e arrivederci", "Pagato con carta", "Cupom fiscal", "Recibo de pagamento", "Obrigado pela preferência", "Obrigado pela sua compra",
                "Pago com cartão", "Valor pago", "Kassabon", "Betaalbewijs", "Kwitantie", "Bedankt voor uw aankoop", "Betaald met pinpas",
                "Betaald met", "領収書", "領収証", "レシート", "お買上げ", "お買い上げ", "ご来店ありがとうございました",
                "カード払い", "お預り", "お釣り", "收据", "收據", "购物小票", "小票",
                "谢谢惠顾", "刷卡支付", "实收", "找零", "영수증", "이용해 주셔서 감사합니다", "카드 결제",
                "받은 금액", "Кассовый чек", "Товарный чек", "Спасибо за покупку", "Оплачено картой", "Квитанция", "إيصال",
                "ايصال", "شكراً لزيارتكم", "شكرا لزيارتكم", "مدفوع بالبطاقة", "المبلغ المدفوع", "Satış fişi", "Makbuz",
                "Bizi tercih ettiğiniz için teşekkürler", "Kartla ödendi", "Struk", "Kwitansi", "Bukti pembayaran", "Terima kasih atas kunjungan anda", "Terima kasih telah berbelanja",
                "Dibayar dengan kartu", "Kembalian", "भुगतान प्राप्त"
            ],
            pointing: [
                "Zwischensumme", "Sous-total", "Imponibile", "Subtotaal", "小計", "小计", "소계",
                "Промежуточный итог", "Ara toplam", "Kasse", "Caisse", "Caja", "Cassa", "Caixa",
                "Kassa", "Kassiererin", "Kassierer", "Reçu", "Recibo", "Чек", "Fiş"
            ],
            headings: [
                "Quittung", "Kassenbon", "Reçu", "Recibo", "Ricevuta", "Scontrino", "Kassabon",
                "Kwitantie", "領収書", "レシート", "收据", "영수증", "Чек", "Кассовый чек",
                "إيصال", "Fiş", "Makbuz", "Struk", "Kwitansi"
            ]
        ),
        .bankStatement: Words(
            settling: [
                "Kontoauszug", "Alter Kontostand", "Neuer Kontostand", "Anfangssaldo", "Endsaldo", "Relevé de compte", "Relevé bancaire",
                "Ancien solde", "Nouveau solde", "Solde initial", "Solde final", "Extracto de cuenta", "Extracto bancario", "Saldo anterior",
                "Saldo inicial", "Saldo final", "Estratto conto", "Saldo iniziale", "Saldo finale", "Saldo contabile", "Extrato bancário",
                "Extrato de conta", "Extrato da conta", "Saldo final do período", "Rekeningafschrift", "Bankafschrift", "Beginsaldo", "Eindsaldo",
                "Vorig saldo", "Nieuw saldo", "取引明細", "入出金明細", "お取引明細", "預金通帳", "期首残高",
                "期末残高", "前月残高", "银行对账单", "对账单", "账户明细", "交易明细", "期初余额",
                "期末余额", "거래내역서", "입출금 내역", "통장 거래내역", "기초 잔액", "기말 잔액", "계좌 거래내역",
                "Выписка по счету", "Выписка по счёту", "Банковская выписка", "Входящий остаток", "Исходящий остаток", "Остаток на начало", "Остаток на конец",
                "كشف حساب", "كشف الحساب", "الرصيد الافتتاحي", "الرصيد الختامي", "Hesap özeti", "Hesap ekstresi", "Açılış bakiyesi",
                "Kapanış bakiyesi", "Devreden bakiye", "Rekening koran", "Mutasi rekening", "Saldo awal", "Saldo akhir", "खाता विवरण",
                "प्रारंभिक शेष", "अंतिम शेष"
            ],
            pointing: [
                "Saldo", "Solde", "Kontonummer", "Numéro de compte", "Número de cuenta", "Numero di conto", "Rekeningnummer",
                "Débit", "Addebiti", "Accrediti", "残高", "余额", "잔액", "Остаток",
                "Bakiye", "الرصيد"
            ],
            headings: []
        ),
        .taxDocument: Words(
            settling: [
                "Steuerbescheid", "Einkommensteuerbescheid", "Lohnsteuerbescheinigung", "Einkommensteuererklärung", "Steuererklärung", "Avis d'imposition", "Déclaration de revenus",
                "Impôt sur le revenu", "Declaración de la renta", "Agencia Tributaria", "Modelo 100", "Dichiarazione dei redditi", "Modello 730", "Certificazione unica",
                "Agenzia delle Entrate", "Declaração de imposto de renda", "Imposto de renda", "Aangifte inkomstenbelasting", "Belastingaanslag", "源泉徴収票", "確定申告書",
                "納税通知書", "个人所得税", "纳税申报表", "完税证明", "원천징수영수증", "종합소득세", "소득세 신고서",
                "Налоговая декларация", "Налоговое уведомление", "Справка о доходах", "إقرار ضريبي", "ضريبة الدخل", "Vergi beyannamesi", "Gelir vergisi",
                "SPT tahunan", "Bukti potong", "Pajak penghasilan"
            ],
            pointing: [
                "Finanzamt", "Steuernummer", "Belastingdienst", "Steuerjahr", "税務署", "税务局", "세무서",
                "Налоговая"
            ],
            headings: []
        ),
        .contract: Words(
            settling: [
                "Mietvertrag", "Mietvertrag für Wohnraum", "Arbeitsvertrag", "Vertragsparteien", "Kündigungsfrist", "Mietbeginn", "Contrat de location",
                "Contrat de location d'habitation", "Contrat de travail", "Entre les soussignés", "Dépôt de garantie", "Début du bail", "Contrato de arrendamiento", "Contrato de alquiler",
                "Contrato de trabajo", "Inicio del contrato", "Contratto di locazione", "Contratto di lavoro", "Deposito cauzionale", "Contrato de arrendamento", "Contrato de locação",
                "Contrato de aluguel", "Contrato de trabalho", "Huurovereenkomst", "Arbeidsovereenkomst", "Waarborgsom", "賃貸借契約書", "雇用契約書",
                "契約書", "契約期間", "租赁合同", "房屋租赁合同", "劳动合同", "合同期限", "出租方",
                "承租方", "임대차 계약서", "임대차계약서", "근로계약서", "계약서", "임대인", "임차인",
                "Договор аренды", "Трудовой договор", "Арендодатель", "Арендатор", "عقد إيجار", "عقد الإيجار", "عقد عمل",
                "المؤجر", "المستأجر", "Kira sözleşmesi", "İş sözleşmesi", "Kiraya veren", "Perjanjian sewa", "Surat perjanjian",
                "Pihak pertama", "Pihak kedua", "अनुबंध", "किरायेदार", "मकान मालिक"
            ],
            pointing: [
                "Vertrag", "Vermieter", "Mieter", "Kaution", "Contrat", "Bailleur", "Locataire",
                "Loyer", "Contrato", "Arrendador", "Arrendatario", "Fianza", "Contratto", "Locatore",
                "Conduttore", "Locador", "Locatário", "Caução", "Huurder", "Verhuurder", "Huur",
                "契約", "貸主", "借主", "合同", "甲方", "乙方", "계약",
                "보증금", "Договор", "Стороны", "عقد", "Sözleşme", "Kiracı", "Depozito",
                "Penyewa", "Kontrak"
            ],
            headings: [
                "Vertrag", "Contrat", "Contrato", "Contratto", "Договор", "Sözleşme", "Perjanjian"
            ]
        ),
        .idDocument: Words(
            settling: [
                "Personalausweis", "Reisepass", "Führerschein", "Aufenthaltstitel", "Carte nationale d'identité", "Passeport", "Permis de conduire",
                "Titre de séjour", "Documento nacional de identidad", "Pasaporte", "Permiso de conducir", "Licencia de conducir", "Carta d'identità", "Passaporto",
                "Patente di guida", "Carteira de identidade", "Cartão de cidadão", "Passaporte", "Carteira de motorista", "Identiteitskaart", "Paspoort",
                "Rijbewijs", "Verblijfsvergunning", "運転免許証", "旅券", "マイナンバーカード", "在留カード", "居民身份证",
                "身份证", "护照", "驾驶证", "주민등록증", "운전면허증", "여권", "Паспорт",
                "Водительское удостоверение", "بطاقة الهوية", "جواز سفر", "جواز السفر", "رخصة القيادة", "Nüfus cüzdanı", "Kimlik kartı",
                "Pasaport", "Sürücü belgesi", "Kartu tanda penduduk", "Paspor", "Surat izin mengemudi"
            ],
            pointing: [
                "Geburtsdatum", "Date de naissance", "Fecha de nacimiento", "Data di nascita", "Data de nascimento", "Geboortedatum", "生年月日",
                "出生日期", "생년월일", "Дата рождения", "تاريخ الميلاد", "Doğum tarihi", "Tanggal lahir", "Staatsangehörigkeit",
                "Nationalité", "Nacionalidad", "Cittadinanza", "Nationaliteit"
            ],
            headings: []
        ),
        .ticket: Words(
            settling: [
                "Bordkarte", "Fahrkarte", "Fahrschein", "Flugticket", "Onlineticket", "Buchungsbestätigung", "Buchungsnummer",
                "Sitzplatz", "Zugbindung", "Carte d'embarquement", "Billet de train", "Billet électronique", "E-billet", "Numéro de réservation",
                "Confirmation de réservation", "Tarjeta de embarque", "Billete de tren", "Billete electrónico", "Localizador", "Código de reserva", "Confirmación de reserva",
                "Carta d'imbarco", "Biglietto ferroviario", "Biglietto del treno", "Biglietto elettronico", "Codice prenotazione", "Conferma prenotazione", "Cartão de embarque",
                "Bilhete de comboio", "Bilhete de trem", "Passagem aérea", "Bilhete eletrônico", "Código de reserva", "Instapkaart", "Treinkaartje",
                "Reserveringsnummer", "Boekingsbevestiging", "Zitplaats", "搭乗券", "乗車券", "特急券", "指定席",
                "予約番号", "搭乗口", "搭乗時刻", "登机牌", "登機證", "火车票", "车票",
                "電子客票", "电子客票", "登机口", "检票口", "탑승권", "승차권", "예약번호",
                "탑승구", "탑승 시간", "Посадочный талон", "Электронный билет", "Билет на поезд", "Номер брони", "Номер бронирования",
                "بطاقة الصعود", "بطاقة صعود الطائرة", "تذكرة القطار", "رقم الحجز", "بوابة الصعود", "Biniş kartı", "Tren bileti",
                "E-bilet", "Rezervasyon kodu", "Rezervasyon numarası", "Tiket kereta", "E-tiket", "Kode booking", "Kode pemesanan",
                "बोर्डिंग पास"
            ],
            pointing: [
                "Abflug", "Ankunft", "Gleis", "Wagen", "Passagier", "Fahrgast", "Flug",
                "Départ", "Arrivée", "Quai", "Siège", "Passager", "Embarquement", "Salida",
                "Llegada", "Andén", "Asiento", "Pasajero", "Vuelo", "Embarque", "Partenza",
                "Arrivo", "Binario", "Carrozza", "Posto", "Passeggero", "Volo", "Imbarco",
                "Partida", "Chegada", "Plataforma", "Assento", "Passageiro", "Voo", "Vertrek",
                "Aankomst", "Spoor", "Rijtuig", "Passagier", "Vlucht", "出発", "到着",
                "座席", "号車", "旅客", "乘客", "出发", "到达", "座位",
                "车厢", "航班", "출발", "도착", "좌석", "탑승객", "항공편",
                "Отправление", "Прибытие", "Место", "Вагон", "Пассажир", "Рейс", "المغادرة",
                "الوصول", "المقعد", "الراكب", "الرحلة", "Kalkış", "Varış", "Koltuk",
                "Yolcu", "Uçuş", "Keberangkatan", "Kedatangan", "Kursi", "Penumpang", "Penerbangan",
                "प्रस्थान", "यात्री"
            ],
            headings: [
                "Billet", "Billete", "Biglietto", "Bilhete", "Fahrkarte", "Билет", "تذكرة",
                "Bilet", "Tiket", "टिकट"
            ]
        ),
        .resume: Words(
            settling: [
                "Lebenslauf", "履歴書", "職務経歴書", "个人简历", "個人簡歷", "简历", "이력서",
                "السيرة الذاتية", "Özgeçmiş", "Daftar riwayat hidup", "Riwayat hidup", "Currículum vítae", "Curriculum vitæ", "बायोडाटा"
            ],
            pointing: [],
            headings: [
                "Lebenslauf", "Berufserfahrung", "Ausbildung", "Kenntnisse", "Sprachen", "Persönliche Daten", "Expérience professionnelle",
                "Expérience", "Formation", "Compétences", "Langues", "Experiencia profesional", "Experiencia laboral", "Experiencia",
                "Formación", "Educación", "Habilidades", "Idiomas", "Esperienza professionale", "Esperienze lavorative", "Esperienza",
                "Istruzione", "Formazione", "Competenze", "Lingue", "Experiência profissional", "Experiência", "Formação acadêmica",
                "Formação", "Competências", "Habilidades", "Werkervaring", "Opleiding", "Vaardigheden", "Talen",
                "職歴", "学歴", "資格", "スキル", "免許・資格", "工作经历", "工作经验",
                "教育背景", "专业技能", "技能", "경력", "학력", "기술", "자격증",
                "Резюме", "Опыт работы", "Образование", "Навыки", "Языки", "الخبرة العملية", "الخبرات",
                "التعليم", "المهارات", "İş deneyimi", "Deneyim", "Eğitim", "Beceriler", "Yetenekler",
                "Pengalaman kerja", "Pengalaman", "Pendidikan", "Keahlian", "Keterampilan", "अनुभव", "शिक्षा",
                "कौशल"
            ]
        ),
        .studyMaterial: Words(
            settling: [
                "Vorlesungsskript", "Vorlesungsnotizen", "Übungsblatt", "Lernziele", "Modulhandbuch", "Notes de cours", "Travaux dirigés",
                "Objectifs d'apprentissage", "Plan de cours", "Apuntes de clase", "Objetivos de aprendizaje", "Guía docente", "Appunti della lezione", "Dispense del corso",
                "Obiettivi di apprendimento", "Notas de aula", "Apostila", "Objetivos de aprendizagem", "Plano de ensino", "Collegeaantekeningen", "Hoorcollege",
                "Leerdoelen", "Werkcollege", "講義ノート", "講義資料", "シラバス", "学習目標", "演習問題",
                "讲义", "课堂笔记", "教学大纲", "学习目标", "课后习题", "강의 노트", "강의노트",
                "강의계획서", "학습 목표", "연습문제", "Конспект лекций", "Конспект лекции", "Учебный план", "Цели обучения",
                "ملاحظات المحاضرة", "أهداف التعلم", "مذكرة المحاضرة", "Ders notları", "Öğrenme hedefleri", "Ders planı", "Catatan kuliah",
                "Materi kuliah", "Tujuan pembelajaran", "Rencana pembelajaran", "व्याख्यान नोट्स", "पाठ्यक्रम"
            ],
            pointing: [
                "Vorlesung", "Klausur", "Hausaufgabe", "Kapitel", "Cours", "Examen", "Chapitre",
                "Devoir", "Lección", "Capítulo", "Tarea", "Lezione", "Esame", "Capitolo",
                "Esercizi", "Aula", "Exame", "Exercícios", "Tentamen", "Hoofdstuk", "Opdracht",
                "講義", "試験", "授業", "课程", "考试", "章节", "강의",
                "시험", "과제", "Лекция", "Экзамен", "Глава", "محاضرة", "امتحان",
                "Ders", "Sınav", "Ödev", "Kuliah", "Ujian", "Tugas", "व्याख्यान",
                "परीक्षा", "अध्याय"
            ],
            headings: []
        )
    ]

    /// formWords: 35 words.
    public static let formWords: [String] = [
            "formular", "bewerbungsformular", "antragsformular", "anmeldeformular", "antrag auf", "formulaire", "formulaire de demande",
            "bulletin d inscription", "solicitud", "formulario", "hoja de inscripción", "modulo di", "domanda di", "scheda di iscrizione",
            "formulário", "requerimento", "ficha de inscrição", "ficha de cadastro", "aanvraagformulier", "inschrijfformulier", "aanmeldformulier",
            "申込書", "申請書", "申込用紙", "申请表", "登记表", "申請表", "报名表",
            "신청서", "지원서", "заявление", "анкета", "başvuru formu", "formulir", "formulir pendaftaran"
        ]

    /// numberedWork: 19 words.
    public static let numberedWork: [String] = [
            "vorlesung", "lektion", "übung", "kapitel", "leçon", "chapitre", "lección",
            "capítulo", "lezione", "capitolo", "aula", "hoorcollege", "hoofdstuk", "лекция",
            "глава", "ders", "kuliah", "pertemuan", "bab"
        ]

    /// letterOpenings: 36 words.
    public static let letterOpenings: [String] = [
            "sehr geehrte", "sehr geehrter", "liebe", "lieber", "madame monsieur", "chère", "cher",
            "estimado", "estimada", "estimados", "gentile", "egregio", "caro", "cara",
            "prezado", "prezada", "geachte", "beste", "уважаемый", "уважаемая", "уважаемые",
            "sayın", "dengan hormat", "kepada yth", "yth", "عزيزي", "عزيزتي", "السيد",
            "السادة", "拝啓", "尊敬的", "친애하는", "안녕하세요", "प्रिय", "महोदय",
            "महोदया"
        ]

    /// letterClosings: 30 words.
    public static let letterClosings: [String] = [
            "mit freundlichen grüßen", "freundliche grüße", "cordialement", "salutations distinguées", "bien à vous", "atentamente", "un saludo",
            "saludos cordiales", "cordiali saluti", "distinti saluti", "atenciosamente", "cumprimentos", "met vriendelijke groet", "met vriendelijke groeten",
            "с уважением", "saygılarımızla", "saygılarımla", "hormat kami", "hormat saya", "salam hormat", "مع خالص التحيات",
            "وتفضلوا بقبول", "مع التحية", "敬具", "此致", "敬礼", "드림", "올림",
            "भवदीय", "आपका"
        ]
}
