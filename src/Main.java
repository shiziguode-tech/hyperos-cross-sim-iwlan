import java.lang.reflect.Method;
public class Main {
    static void log(String s){ System.out.println(s); System.out.flush(); }
    public static void main(String[] args) {
        int subId = args.length > 0 ? Integer.parseInt(args[0]) : 5;
        try {
            android.os.Looper.prepareMainLooper();
            Class<?> sm = Class.forName("android.os.ServiceManager");
            Object binder = sm.getMethod("getService", String.class).invoke(null, "isub");
            log("isub binder: " + binder);
            Class<?> stub = Class.forName("com.android.internal.telephony.ISub$Stub");
            Object isub = stub.getMethod("asInterface", Class.forName("android.os.IBinder")).invoke(null, binder);
            log("isub: " + isub);
            for (Method m : isub.getClass().getMethods()) {
                if (m.getName().toLowerCase().contains("subscriptionproperty") || m.getName().toLowerCase().contains("crosssim"))
                    log("method: " + m);
            }
            Method set = null;
            for (Method m : isub.getClass().getMethods())
                if (m.getName().equals("setSubscriptionProperty")) set = m;
            if (set == null) { log("setSubscriptionProperty not found"); return; }
            log("calling " + set);
            set.invoke(isub, subId, "cross_sim_calling_enabled", "1");
            set.invoke(isub, subId, "wfc_ims_enabled", "1");
            set.invoke(isub, subId, "wfc_ims_mode", "2");
            set.invoke(isub, subId, "wfc_ims_roaming_enabled", "1");
            log("wfc props set");
            log("setSubscriptionProperty done subId=" + subId);
        } catch (Throwable t) {
            log("FAILED: " + t);
            if (t.getCause() != null) log("cause: " + t.getCause());
            t.printStackTrace();
        }
    }
}
