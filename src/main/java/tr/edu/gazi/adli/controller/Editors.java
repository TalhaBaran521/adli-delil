package tr.edu.gazi.adli.controller;
import java.sql.SQLException;
import java.util.Map;
import javafx.stage.Window;
import tr.edu.gazi.adli.model.Page;
import tr.edu.gazi.adli.service.EvidenceService;

final class Editors {
    private final EvidenceService service;
    private final Window owner;
    Editors(EvidenceService service,Window owner){this.service=service;this.owner=owner;}
    void newUser() {
        var form=new Form(owner,"Yeni kullanıcı ekle");
        var name=form.text("Ad soyad","");
        var badge=form.text("Sicil numarası","");
        var login=form.text("Hesap adı","adli_u_");
        var password=form.password();
        var role=form.role("Adli Personel");
        var transfer=form.check("Transfer yetkisi",false);
        form.submit(()->service.createUser(badge.get(),name.get(),login.get(),password.get(),role.get(),transfer.get()));
    }
    void open(Page page,Map<String,String> record,boolean editing) throws SQLException {
        var f=new Form(owner,page.title+" · "+(editing?"Güncelle":"Yeni kayıt"));
        Integer id=editing?Integer.valueOf(record.getOrDefault("id",record.getOrDefault("personel","0"))):null;
        switch(page){
            case OLAY,DTUR,ITUR -> {
                var name=f.text("Ad",record.get("ad"));
                var code=page==Page.OLAY?f.text("Olay kodu",record.get("kod")):null;
                var addr=page==Page.OLAY?f.text("Adres",record.get("adres")):null;
                f.submit(()->service.catalog(page,editing?"Güncelle":"Ekle",id,name.get(),code==null?null:code.get(),addr==null?null:addr.get()));
            }
            case DELIL -> {
                var code=editing?null:f.text("Delil kodu","");
                var place=editing?null:f.pick("Olay yeri",service.list(Page.OLAY),"ad");
                var type=editing?null:f.pick("Delil türü",service.list(Page.DTUR),"ad");
                var desc=f.text("Açıklama",record.get("aciklama"));
                f.submit(()->service.evidence(id,editing?null:code.get(),editing?null:place.get(),editing?null:type.get(),desc.get()));
            }
            case INCELEME -> {
                var item=editing?null:f.pick("Delil",service.list(Page.DELIL),"kod");
                var type=editing?null:f.pick("İnceleme türü",service.list(Page.ITUR),"ad");
                var note=f.text("Bulgu",record.get("bulgu"));
                f.submit(()->service.review(id,editing?null:item.get(),editing?null:type.get(),note.get()));
            }
            case PERSONEL -> {
                var badge=f.text("Sicil",record.get("sicil")); var name=f.text("Ad soyad",record.get("ad"));
                var active=f.check("Aktif",!editing||Boolean.parseBoolean(record.get("aktif")));
                var rights=f.check("Transfer yetkisi",Boolean.parseBoolean(record.get("transfer_yetkisi")));
                f.submit(()->service.person(id,badge.get(),name.get(),active.get(),rights.get()));
            }
            case HESAP -> {
                var person=editing?null:f.pick("Personel",service.staffWithoutAccount(),"ad");
                var login=editing?null:f.text("Kullanıcı adı","adli_u_"); var password=editing?null:f.password();
                var role=f.role(record.getOrDefault("rol","Adli Personel")); var active=f.check("Aktif",!editing||Boolean.parseBoolean(record.get("aktif")));
                f.submit(()->service.account(editing?id:person.get(),editing?null:login.get(),role.get(),active.get(),editing?null:password.get()));
            }
            case GOREV -> {
                var place=f.pick("Olay yeri",service.list(Page.OLAY),"ad"); var person=f.pick("Personel",service.list(Page.PERSONEL),"ad");
                f.submit(()->service.assign(place.get(),person.get(),true));
            }
            case TRANSFER -> {
                var item=f.pick("Delil",service.list(Page.DELIL),"kod"); var recipient=f.pick("Alıcı",service.list(Page.PERSONEL),"ad");
                var reason=f.text("Teslim gerekçesi",""); f.submit(()->service.transfer(item.get(),recipient.get(),reason.get()));
            }
            default -> throw new IllegalArgumentException("Geçersiz ekran.");
        }
    }
}
