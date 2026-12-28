package tr.edu.gazi.adli.model;
public enum Report {
    OLAY("Olay yerindeki deliller","SELECT * FROM adli.v_delil WHERE olay=? ORDER BY kod"),
    ZIMMET("Personelin zimmetindeki deliller","SELECT * FROM adli.v_delil WHERE sorumlu=? ORDER BY kod"),
    GECMIS("Kronolojik teslim geçmişi","SELECT * FROM adli.v_zincir WHERE delil=? ORDER BY zaman,id"),
    BEKLEYEN("İnceleme bekleyen deliller","SELECT d.* FROM adli.v_delil d WHERE NOT EXISTS(SELECT FROM adli.v_inceleme i WHERE i.delil=d.id) ORDER BY kod"),
    TUR("Türe göre delil sayısı","SELECT t.ad, count(d.id) AS toplam FROM adli.v_dtur t LEFT JOIN adli.v_delil d ON d.tur=t.id GROUP BY t.id,t.ad ORDER BY toplam DESC,t.ad"),
    DAGILIM("Olay yerlerine göre dağılım","SELECT o.kod,o.ad,count(d.id) AS toplam FROM adli.v_olay o LEFT JOIN adli.v_delil d ON d.olay=o.id GROUP BY o.id,o.kod,o.ad ORDER BY toplam DESC,o.kod"),
    UZMAN("En fazla inceleme yapanlar","WITH sayim AS (SELECT uzman,uzman_adi,count(*) AS toplam FROM adli.v_inceleme GROUP BY uzman,uzman_adi HAVING count(*)>0) SELECT * FROM sayim WHERE toplam=(SELECT max(toplam) FROM sayim) ORDER BY uzman"),
    TARIH("Tarih aralığındaki transferler","SELECT * FROM adli.v_transfer WHERE zaman>=?::date AND zaman<(?::date+1) ORDER BY zaman,id");
    public final String title,sql;
    Report(String title,String sql) { this.title=title; this.sql=sql; }
    @Override public String toString() { return title; }
}
