# AkılAl - AI Karar Asistanı Kullanım Kılavuzu

## 🎯 Uygulama Nasıl Çalışır?

AkılAl, karmaşık kararları vermenize yardımcı olan AI destekli bir uygulamadır. Hem **evet/hayır** kararları hem de **çoklu seçenekli** kararlar için objektif değerlendirme sağlar.

## 📋 Karar Verme Süreci

### 1. **Karar Başlığı**
- Vermek istediğiniz kararı açık bir şekilde yazın
- **Evet/Hayır Kararları**: "Bugün dışarı çıkmalı mıyım?", "Yeni araba almalı mıyım?"
- **Çoklu Seçenekli Kararlar**: "Hangi bölümü seçmeliyim?", "Hangi kahveyi içmeliyim?"

### 2. **Seçenekler**
Kararınızın türüne göre seçeneklerinizi belirleyin:

#### **Evet/Hayır Kararları:**
- Varsayılan olarak "Evet" ve "Hayır" seçenekleri gelir
- Bu seçenekleri kullanabilir veya değiştirebilirsiniz

#### **Çoklu Seçenekli Kararlar:**
- Karşılaştırmak istediğiniz tüm seçenekleri ekleyin
- Örnek: "Bilgisayar Mühendisliği", "Elektrik Mühendisliği", "Makine Mühendisliği"
- İstediğiniz kadar seçenek ekleyebilirsiniz (minimum 2)

### 3. **Faktörler (Her Seçenek İçin)**
Her seçenek için ayrı ayrı faktörler ekleyebilirsiniz:

#### **AI Önerileri:**
AI her seçenek için dikkate almanız gereken faktörleri önerir:

- **Artı (PRO)**: O seçeneği destekleyen, olumlu faktörler (+puan)
- **Eksi (CON)**: O seçeneği engelleyen, olumsuz faktörler (-puan)

#### **Önem Derecesi (1-5 Yıldız):**
- ⭐ **1 Yıldız**: Az önemli (düşük etki)
- ⭐⭐ **2 Yıldız**: Biraz önemli
- ⭐⭐⭐ **3 Yıldız**: Orta önemli
- ⭐⭐⭐⭐ **4 Yıldız**: Çok önemli
- ⭐⭐⭐⭐⭐ **5 Yıldız**: Kritik önemde (yüksek etki)

### 4. **Faktör Seçimi**
- AI'ın önerdiği faktörlerden size uygun olanları seçin
- Her faktör için önem derecesi ve türünü ayarlayın
- Seçenekler arasında geçiş yaparak her biri için faktör ekleyin

## 🔢 Puan Hesaplama Sistemi

### **Formül:**
```
Seçenek Puanı = Σ(Önem Derecesi × Faktör Türü)
```

### **Örnek Hesaplama (Bölüm Seçimi):**

**Bilgisayar Mühendisliği:**
- İş imkanları: 5 yıldız × (+1) = +5 puan
- Yüksek maaş: 4 yıldız × (+1) = +4 puan
- Zor dersler: 3 yıldız × (-1) = -3 puan
- **Toplam: +5 + 4 + (-3) = +6 puan**

**Elektrik Mühendisliği:**
- İyi kariyer: 4 yıldız × (+1) = +4 puan
- Pratik beceriler: 3 yıldız × (+1) = +3 puan
- Az iş imkanı: 2 yıldız × (-1) = -2 puan
- **Toplam: +4 + 3 + (-2) = +5 puan**

**Sonuç:** Bilgisayar Mühendisliği (+6) > Elektrik Mühendisliği (+5)

### **Puan Yorumlama:**
- **Pozitif Puan**: Artı faktörler ağır basıyor (iyi seçenek)
- **Negatif Puan**: Eksi faktörler ağır basıyor (kötü seçenek)
- **Yüksek Puan**: Daha iyi seçenek
- **Düşük Puan**: Daha kötü seçenek

## 📊 Puan Karşılaştırması Grafiği

### **Grafik Ne Gösterir:**
- Her seçeneğin toplam puanını çubuk grafik olarak
- En yüksek puanlı seçenek "En İyi" olarak işaretlenir
- Seçenekler arasındaki farkları görsel olarak karşılaştırır

### **Nasıl Yorumlanır:**
1. **En Uzun Çubuk**: En iyi seçenek
2. **Çubuk Renkleri**: Farklı seçenekleri ayırt etmek için
3. **Puan Değerleri**: Her çubuğun üzerinde gösterilir

## 🎯 En İyi Seçenek Nasıl Belirlenir?

### **Otomatik Hesaplama:**
- Sistem tüm seçeneklerin puanlarını hesaplar
- En yüksek puana sahip seçenek "En İyi" olarak işaretlenir
- Eşitlik durumunda ilk bulunan seçenek seçilir

### **Faktörler:**
- **Objektif Değerlendirme**: Duygusal kararlar yerine sayısal analiz
- **Ağırlıklı Hesaplama**: Önemli faktörler daha fazla etki eder
- **Karşılaştırmalı Analiz**: Tüm seçenekler aynı kriterlerle değerlendirilir

## 💡 Kullanım İpuçları

### **Karar Türü Seçimi:**
- **Evet/Hayır**: Basit, iki seçenekli kararlar için
- **Çoklu Seçenek**: 3 veya daha fazla alternatif arasından seçim yaparken

### **Etkili Faktör Seçimi:**
- Kararınızı gerçekten etkileyecek faktörleri seçin
- Çok benzer faktörleri tekrarlamayın
- Her seçenek için hem artı hem eksi faktörleri dahil edin

### **Önem Derecesi Belirleme:**
- Size en çok önemli olan faktörlere 4-5 yıldız verin
- Orta önemde olanlara 2-3 yıldız
- Az önemli olanlara 1 yıldız verin

### **Objektif Değerlendirme:**
- Duygusal tercihlerinizi bir kenara bırakın
- Faktörleri gerçekçi şekilde değerlendirin
- Uzun vadeli sonuçları düşünün

### **Çoklu Seçenekli Kararlar İçin:**
- Tüm seçenekleri adil şekilde değerlendirin
- Her seçenek için benzer sayıda faktör eklemeye çalışın
- Seçenekler arasında geçiş yaparak karşılaştırın

## 🔄 Karar Güncelleme

- Kararınızı istediğiniz zaman düzenleyebilirsiniz
- Yeni faktörler ekleyebilir, mevcut olanları değiştirebilirsiniz
- Puanlar otomatik olarak yeniden hesaplanır

## 🤖 AI Özellikleri

### **Öneri Sistemi:**
- Kararınıza uygun faktörler önerir
- Hem artı hem eksi faktörleri dengeli şekilde sunar
- Türkçe olarak anlaşılır öneriler verir

### **Akıllı Analiz:**
- Karar matrisinizi analiz eder
- Sonuçları açıklar
- Potansiyel sorunları tespit eder

---

## 📞 Destek

Uygulama hakkında sorularınız için lütfen geliştirici ile iletişime geçin.

**Başarılı kararlar! 🎯**