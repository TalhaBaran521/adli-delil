package tr.edu.gazi.adli.model;
public enum Page {
    OLAY("Olay yerleri","v_olay"), DELIL("Deliller","v_delil"), INCELEME("İncelemeler","v_inceleme"),
    TRANSFER("Delil transferi","v_transfer"), ZINCIR("Teslim zinciri","v_zincir"),
    DTUR("Delil türleri","v_dtur"), ITUR("İnceleme türleri","v_itur"), PERSONEL("Personeller","v_personel"),
    HESAP("Kullanıcı hesapları","v_hesap"), GOREV("Olay görevlendirmeleri","v_gorev");
    public final String title, view;
    Page(String title,String view) { this.title=title; this.view=view; }
    public boolean adminOnly() { return switch(this) { case DTUR,ITUR,PERSONEL,HESAP,GOREV -> true; default -> false; }; }
}

