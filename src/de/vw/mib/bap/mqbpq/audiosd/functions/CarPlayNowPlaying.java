package de.vw.mib.bap.mqbpq.audiosd.functions;

/**
 * CarPlay now playing -> cluster (PQ MFA).
 * Reads the iAP2 driver's PPS object /pps/services/multimedia/iap2/nowplaying
 * (needs [nowplaying] enable=yes in the iAP2 config) once per second and asks
 * CurrentStationInfo to resend its BAP status when the track changes.
 * Java 1.4 / J9 Foundation: no generics, no StringBuilder, no regex, no class literals.
 */
public final class CarPlayNowPlaying implements Runnable {
    private static final String PPS = "/pps/services/multimedia/iap2/nowplaying";
    private static final long POLL_MS = 1000L;

    private static volatile String title = "";
    private static volatile String artist = "";
    private static volatile String album = "";
    private static CurrentStationInfo station = null;
    private static boolean started = false;
    private static final Object LOCK = new Object();

    private CarPlayNowPlaying() {
    }

    static void register(CurrentStationInfo currentStationInfo) {
        boolean start = false;
        synchronized (LOCK) {
            station = currentStationInfo;
            if (!started) {
                started = true;
                start = true;
            }
        }
        log("registered, PPS reader v2");
        if (start) {
            try {
                Thread thread = new Thread(new CarPlayNowPlaying(), "CarPlayNowPlayingPPS");
                thread.setDaemon(true);
                thread.setPriority(Thread.MIN_PRIORITY);
                thread.start();
            }
            catch (Throwable t) {
                log("could not start reader thread");
            }
        }
    }

    public void run() {
        while (true) {
            try {
                poll();
            }
            catch (Throwable t) {
                log("poll error");
            }
            try {
                Thread.sleep(POLL_MS);
            }
            catch (Throwable t) {
            }
        }
    }

    private static void poll() {
        byte[] data = readFile(PPS);
        String newTitle = "";
        String newArtist = "";
        String newAlbum = "";
        if (data != null) {
            String text;
            try {
                text = new String(data, "UTF-8");
            }
            catch (Throwable t) {
                text = new String(data);
            }
            newTitle = value(text, "MediaItemTitle");
            newArtist = value(text, "MediaItemArtist");
            newAlbum = value(text, "MediaItemAlbumTitle");
        }
        if (newTitle.equals(title) && newArtist.equals(artist) && newAlbum.equals(album)) {
            return;
        }
        title = newTitle;
        artist = newArtist;
        album = newAlbum;
        StringBuffer sb = new StringBuffer("track: ");
        sb.append(newArtist).append(" - ").append(newTitle);
        log(sb.toString());
        CurrentStationInfo currentStationInfo;
        synchronized (LOCK) {
            currentStationInfo = station;
        }
        if (currentStationInfo != null) {
            currentStationInfo.carPlayNowPlayingChanged();
        }
    }

    /** PPS line format: "key:encoding:value" ("MediaItemTitle::Song"). */
    static String value(String text, String key) {
        String prefix = new StringBuffer(key).append(':').toString();
        int pos = 0;
        int len = text.length();
        while (pos < len) {
            int end = text.indexOf('\n', pos);
            if (end < 0) {
                end = len;
            }
            if (text.startsWith(prefix, pos)) {
                int second = text.indexOf(':', pos + prefix.length());
                if (second >= 0 && second < end) {
                    return text.substring(second + 1, end).trim();
                }
            }
            pos = end + 1;
        }
        return "";
    }

    private static byte[] readFile(String path) {
        java.io.FileInputStream in = null;
        try {
            java.io.File file = new java.io.File(path);
            if (!file.exists()) {
                return null;
            }
            in = new java.io.FileInputStream(file);
            java.io.ByteArrayOutputStream out = new java.io.ByteArrayOutputStream(1024);
            byte[] buffer = new byte[1024];
            int n;
            while ((n = in.read(buffer)) > 0) {
                out.write(buffer, 0, n);
                if (out.size() > 16384) {
                    break;
                }
            }
            return out.toByteArray();
        }
        catch (Throwable t) {
            return null;
        }
        finally {
            try {
                if (in != null) {
                    in.close();
                }
            }
            catch (Throwable t) {
            }
        }
    }

    static void log(String message) {
        // release build: no logging
    }

    public static boolean hasData() {
        return title.length() != 0;
    }

    public static String getTitle() {
        return title;
    }

    public static String getArtist() {
        return artist;
    }

    public static String getAlbum() {
        return album;
    }
}
