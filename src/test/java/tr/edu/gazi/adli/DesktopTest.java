package tr.edu.gazi.adli;

import java.util.concurrent.*;
import javafx.application.Platform;
import javafx.scene.Node;
import javafx.scene.Parent;
import javafx.scene.control.*;
import javafx.stage.Stage;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;
import static org.junit.jupiter.api.Assertions.*;

class DesktopTest {
    private static <T extends Node> T find(Parent parent,Class<T> type,String caption){
        for(Node node:parent.getChildrenUnmodifiable()){
            if(type.isInstance(node) && (caption==null || node instanceof Labeled label && caption.equals(label.getText()))) return type.cast(node);
            if(node instanceof Parent nested){
                T result=find(nested,type,caption);
                if(result!=null)return result;
            }
        }
        return null;
    }

    @Test @EnabledIfEnvironmentVariable(named="ADLI_TEST_PASSWORD",matches=".+")
    void loginDashboardSearchAndLogout() throws Exception {
        Platform.startup(()->Platform.setImplicitExit(false));
        var done=new CompletableFuture<Void>();
        Platform.runLater(()->{
            var main=new Main();var stage=new Stage();
            try {
                main.start(stage);
                var root=stage.getScene().getRoot();
                find(root,TextField.class,null).setText("G003");
                find(root,PasswordField.class,null).setText(System.getenv("ADLI_TEST_PASSWORD"));
                find(root,Button.class,"Giriş yap").fire();
                root=stage.getScene().getRoot();root.applyCss();root.layout();
                assertNotNull(find(root,Label.class,"Emre Akın"));
                find(root,Button.class,"Oturumu kapat").fire();
                root=stage.getScene().getRoot();
                find(root,TextField.class,null).setText("admin");
                find(root,PasswordField.class,null).setText(System.getenv("ADLI_TEST_PASSWORD"));
                find(root,Button.class,"Giriş yap").fire();
                root=stage.getScene().getRoot();root.applyCss();root.layout();
                assertNotNull(find(root,Label.class,"Kontrol paneli"));
                find(root,Button.class,"Deliller").fire();
                find(root,TextField.class,null).setText("D-002");
                assertEquals(1,find(root,TableView.class,null).getItems().size());
                find(root,Button.class,"Raporlar").fire();
                find(root,Button.class,"Oturumu kapat").fire();
                assertNotNull(find(stage.getScene().getRoot(),PasswordField.class,null));
                done.complete(null);
            }catch(Throwable ex){done.completeExceptionally(ex);}
            finally{stage.close();main.stop();}
        });
        try{done.get(20,TimeUnit.SECONDS);}finally{Platform.exit();}
    }
}
