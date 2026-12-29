package tr.edu.gazi.adli.controller;

import java.time.LocalDate;
import java.util.*;
import javafx.beans.property.SimpleStringProperty;
import javafx.collections.*;
import javafx.collections.transformation.*;
import javafx.geometry.Insets;
import javafx.scene.control.*;
import javafx.scene.layout.*;
import javafx.stage.Window;
import tr.edu.gazi.adli.model.*;
import tr.edu.gazi.adli.service.EvidenceService;
import tr.edu.gazi.adli.util.Messages;

public final class Workspace extends BorderPane {
    private final Window owner;
    private final EvidenceService service;
    private final Editors editors;
    private final VBox body=new VBox(14);
    private final TableView<List<String>> table=new TableView<>();
    private final TextField search=new TextField();
    private List<String> labels=List.of();
    private static final Locale TR=Locale.forLanguageTag("tr");
    public Workspace(Window owner,EvidenceService service,Runnable logout) throws Exception {
        this.owner=owner;this.service=service;editors=new Editors(service,owner);
        var nav=new VBox(3);nav.getStyleClass().add("nav");
        nav.getChildren().addAll(new Label(service.session.ad()),new Label(service.session.rol()),new Separator(),button("Kontrol paneli",this::dashboard));
        for(Page p:Page.values()) if(!p.adminOnly()||service.session.yonetici()) nav.getChildren().add(button(p.title,()->page(p)));
        if(service.session.yonetici()) nav.getChildren().add(button("Raporlar",this::reports));
        nav.getChildren().add(button("Oturumu kapat",logout::run));
        var scroll=new ScrollPane(nav);scroll.setFitToWidth(true);scroll.setPrefWidth(205);setLeft(scroll);
        body.setPadding(new Insets(24));setCenter(body);
        search.setPromptText("Tabloda ara…");table.setPlaceholder(new Label("Gösterilecek kayıt yok."));VBox.setVgrow(table,Priority.ALWAYS);
        dashboard();
    }
    private Button button(String caption,Form.RunnableChecked action) {
        var b=new Button(caption); b.setOnAction(e->{try{action.run();}catch(Exception ex){error(owner,ex);}});return b;
    }
    static void error(Window owner,Exception ex){
        var alert=new Alert(Alert.AlertType.ERROR,Messages.describe(ex));alert.initOwner(owner);alert.setHeaderText("İşlem tamamlanamadı");alert.showAndWait();
    }
    private Label title(String value){var label=new Label(value);label.getStyleClass().add("heading");return label;}
    private void dashboard() throws Exception {
        var cards=new FlowPane(12,12);
        for(Page p:List.of(Page.OLAY,Page.DELIL,Page.INCELEME,Page.TRANSFER)){
            var n=service.list(p).values().size(); var card=new VBox(8,title(String.valueOf(n)),button(p.title,()->page(p)));card.getStyleClass().add("card");cards.getChildren().add(card);
        }
        body.getChildren().setAll(title("Kontrol paneli"),cards,new Label("Son teslim hareketleri"),table);
        var rows=service.list(Page.ZINCIR); var latest=rows.values().reversed().stream().limit(8).toList();search.clear();show(new Rows(rows.columns(),latest));
    }
    private void page(Page p) throws Exception {
        var bar=new FlowPane(8,8);
        boolean catalog=p==Page.OLAY||p==Page.ITUR||p==Page.DTUR;
        boolean writable=p!=Page.ZINCIR && (!catalog||service.session.yonetici());
        if(writable){
            if(p==Page.HESAP){
                bar.getChildren().add(button("Yeni kullanıcı ekle",()->{editors.newUser();page(p);}));
            }
            String addLabel=switch(p){
                case HESAP -> "Mevcut personele hesap aç";
                case TRANSFER -> "Teslim et";
                default -> "Yeni kayıt";
            };
            bar.getChildren().add(button(addLabel,()->{editors.open(p,Map.of(),false);page(p);}));
            if(p!=Page.TRANSFER && p!=Page.GOREV) bar.getChildren().add(button("Güncelle",()->{editors.open(p,selected(),true);page(p);}));
            if(catalog||p==Page.GOREV) bar.getChildren().add(button(p==Page.GOREV?"Görevi kaldır":"Sil",()->remove(p)));
        }
        bar.getChildren().add(button("Yenile",()->page(p)));
        body.getChildren().setAll(title(p.title),bar,search,table);search.clear();show(service.list(p));
    }
    private void remove(Page p) throws Exception {
        var row=selected(); var ok=new ButtonType("Onayla",ButtonBar.ButtonData.OK_DONE);
        var confirm=new Alert(Alert.AlertType.CONFIRMATION,"Seçili kayıt kaldırılsın mı?",ok,ButtonType.CANCEL);
        confirm.initOwner(owner);confirm.setHeaderText(p.title);
        if(confirm.showAndWait().orElse(ButtonType.CANCEL)!=ok)return;
        if(p==Page.GOREV)service.assign(Integer.parseInt(row.get("olay")),Integer.parseInt(row.get("personel")),false);
        else service.catalog(p,"Sil",Integer.valueOf(row.get("id")),null,null,null);
        page(p);
    }
    private Map<String,String> selected(){
        var row=table.getSelectionModel().getSelectedItem();
        if(row==null)throw new IllegalArgumentException("Önce tablodan bir kayıt seçin.");
        var result=new HashMap<String,String>();for(int i=0;i<labels.size();i++)result.put(labels.get(i),row.get(i));return result;
    }
    private static String heading(String col){
        return switch(col){case "id"->"No";case "aciklama"->"Açıklama";case "gonderen"->"Gönderen";case "alici"->"Alıcı";case "tur"->"Tür no";case "olay"->"Olay no";case "islem"->"İşlem";case "gerekce"->"Gerekçe";case "sorumlu_adi"->"Sorumlu adı";case "tur_adi"->"Tür adı";case "uzman_adi"->"Uzman adı";default ->col.substring(0,1).toUpperCase(TR)+col.substring(1).replace('_',' ');};
    }
    private void show(Rows rows){
        labels=rows.columns();table.getColumns().clear();
        for(int i=0;i<labels.size();i++){
            final int idx=i;
            String label=labels.get(i);
            var column=new TableColumn<List<String>,String>(heading(label));
            column.setPrefWidth(label.equals("zaman") || label.equals("toplama") ? 220 : 126);
            column.setCellValueFactory(c->new SimpleStringProperty(c.getValue().get(idx)));
            column.setCellFactory(col -> new TableCell<>() {
                private final Tooltip fullText = new Tooltip();
                {
                    fullText.setWrapText(true);
                    fullText.setMaxWidth(480);
                    fullText.setShowDuration(javafx.util.Duration.INDEFINITE);
                    fullText.textProperty().bind(textProperty());
                }

                @Override
                protected void updateItem(String value, boolean empty) {
                    super.updateItem(value, empty);
                    setText(empty ? null : value);
                    setTooltip(empty || value == null || value.isBlank() ? null : fullText);
                }
            });
            table.getColumns().add(column);
        }
        var filtered=new FilteredList<>(FXCollections.observableArrayList(rows.values()));
        filtered.predicateProperty().bind(search.textProperty().map(q->r->r.stream().anyMatch(v->v.toLowerCase(TR).contains(q.toLowerCase(TR)))));
        var sorted=new SortedList<>(filtered);sorted.comparatorProperty().bind(table.comparatorProperty());table.setItems(sorted);
    }
    private void reports(){
        var options=new ComboBox<Report>();options.getItems().addAll(Report.values());
        var params=new FlowPane(8,8);
        body.getChildren().setAll(title("Raporlar"),options,params,search,table);search.clear();
        options.setOnAction(e->{try{reportControls(options.getValue(),params);}catch(Exception ex){error(owner,ex);}});
        options.getSelectionModel().selectFirst();
    }
    private void reportControls(Report report,FlowPane params) throws Exception {
        params.getChildren().clear();show(new Rows(List.of(),List.of()));
        Page source=switch(report){case OLAY->Page.OLAY;case ZIMMET->Page.PERSONEL;case GECMIS->Page.DELIL;default->null;};
        Form.RunnableChecked run;
        if (source != null) {
            var pick = new ComboBox<Form.Choice>();
            pick.getItems().addAll(Form.choices(service.list(source), source == Page.DELIL ? "kod" : "ad"));
            pick.setPromptText(source.title);
            params.getChildren().add(pick);
            run = () -> {
                if (pick.getValue() == null) throw new IllegalArgumentException("Rapor için kayıt seçin.");
                show(service.report(report, pick.getValue().id()));
            };
        } else if (report == Report.TARIH) {
            var start = new DatePicker(LocalDate.now().minusMonths(1));
            var end = new DatePicker(LocalDate.now());
            params.getChildren().addAll(new Label("Başlangıç"), start, new Label("Bitiş"), end);
            run = () -> {
                if (start.getValue() == null || end.getValue() == null || end.getValue().isBefore(start.getValue())) {
                    throw new IllegalArgumentException("Geçerli bir tarih aralığı seçin.");
                }
                show(service.report(report, start.getValue(), end.getValue()));
            };
        } else {
            run = () -> show(service.report(report));
        }
        params.getChildren().add(button("Raporu getir", run));
    }
}
