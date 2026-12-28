package tr.edu.gazi.adli;
import javafx.application.Application;
import javafx.geometry.*;
import javafx.scene.Scene;
import javafx.scene.control.*;
import javafx.scene.layout.*;
import javafx.stage.Stage;
import tr.edu.gazi.adli.controller.Workspace;
import tr.edu.gazi.adli.service.LoginService;
import tr.edu.gazi.adli.service.EvidenceService;
import tr.edu.gazi.adli.util.Messages;

public final class Main extends Application {
    private EvidenceService service;
    private Stage stage;
    public static void main(String[] args){launch(args);}
    @Override public void start(Stage stage){this.stage=stage;stage.setTitle("Dijital Adli Delil ve Olay Yeri Yönetim Sistemi");login();stage.show();}
    private void login(){
        var user=new TextField(); var password=new PasswordField(); var status=new Label(); status.getStyleClass().add("error");
        var submit=new Button("Giriş yap"); submit.setDefaultButton(true);
        var title=new Label("Adli Delil"); title.getStyleClass().add("heading");
        var card=new VBox(12,title,new Label("Dijital delil ve olay yeri yönetimi"),new Label("Kullanıcı adı, ad soyad veya sicil no"),user,new Label("Parola"),password,submit,status);
        card.setMaxSize(420,Region.USE_PREF_SIZE); card.getStyleClass().add("card");status.setWrapText(true);
        stage.setScene(scene(new StackPane(card),880,590));
        submit.setOnAction(event->{
            try {
                service=LoginService.login(user.getText(),password.getText()); password.clear();
                var workspace=new Workspace(stage,service,()->{closeSession();login();});
                stage.setScene(scene(workspace,1180,740));
            } catch(LoginService.DuplicateNameException ex){user.requestFocus();user.selectAll();status.setText(ex.getMessage());}
            catch(Exception ex){closeSession();status.setText(Messages.describe(ex));}
        });
    }
    private Scene scene(Region root,int width,int height){
        var scene=new Scene(root,width,height); scene.getStylesheets().add(Main.class.getResource("/style.css").toExternalForm());return scene;
    }
    private void closeSession(){if(service!=null){try{service.close();}catch(java.sql.SQLException ignored){} service=null;}}
    @Override public void stop(){closeSession();}
}
