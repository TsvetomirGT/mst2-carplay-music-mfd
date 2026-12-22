/** Loads and initialises the given classes; run with -Xverify:all. Exit code 1 on any failure. */
public class Verify {
    public static void main(String[] names) {
        boolean ok = true;
        for (int i = 0; i < names.length; i++) {
            try {
                Class.forName(names[i]);
                System.out.println("verified " + names[i]);
            } catch (Throwable t) {
                ok = false;
                System.out.println("FAILED " + names[i] + ": " + t);
            }
        }
        System.exit(ok ? 0 : 1);
    }
}
