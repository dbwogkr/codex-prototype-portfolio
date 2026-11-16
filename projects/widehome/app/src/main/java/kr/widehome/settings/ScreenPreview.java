package kr.widehome.settings;

import android.content.Context;
import android.graphics.Canvas;
import android.graphics.Color;
import android.graphics.Paint;
import android.graphics.RectF;
import android.graphics.Typeface;
import android.view.View;

/** Schematic preview using abstract icons, independent of installed applications. */
public final class ScreenPreview extends View {
    private final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG);
    private final LayoutPlan plan;
    private boolean apps;
    private final int[] colors = {0xFF72B6FF,0xFFA9E3B5,0xFFE5B084,0xFFC9B4E5,0xFFF0CD7A,0xFF80D3D4};
    public ScreenPreview(Context context, LayoutPlan plan) {
        super(context); this.plan = plan;
        setImportantForAccessibility(IMPORTANT_FOR_ACCESSIBILITY_YES);
        updateDescription();
    }
    public void setApps(boolean value) { apps = value; updateDescription(); invalidate(); }
    public void updateDescription() {
        setContentDescription((apps ? "앱스" : "홈") + " 화면 개념 미리보기, "
            + (apps ? plan.appsColumns : plan.homeColumns) + "열 " + (apps ? plan.appsRows : plan.homeRows)
            + "행. 실제 휴대폰에 적용되지 않습니다.");
    }
    private void rounded(Canvas c, float x, float y, float w, float h, float radius, int color) {
        paint.setColor(color); c.drawRoundRect(new RectF(x,y,x+w,y+h),radius,radius,paint);
    }
    @Override protected void onDraw(Canvas c) {
        super.onDraw(c);
        float d = getResources().getDisplayMetrics().density;
        float h = getHeight(), w = Math.min(getWidth() - 24*d, h * .56f), left = (getWidth()-w)/2;
        rounded(c,left,2*d,w,h-4*d,28*d,0xFF2D3B3F);
        float pad = 6*d, sx=left+pad, sy=8*d, sw=w-pad*2, sh=h-16*d;
        rounded(c,sx,sy,sw,sh,23*d,apps ? 0xFF19262D : 0xFF203A3F);
        paint.setColor(0xFFE9F1EE); paint.setTypeface(Typeface.create("sans-serif-medium",Typeface.NORMAL));
        paint.setTextSize(9*d); c.drawText("9:41",sx+14*d,sy+20*d,paint);
        rounded(c,sx+sw/2-18*d,sy+7*d,36*d,6*d,4*d,0xFF10191D);
        paint.setColor(0xFF99B3B0); paint.setTextSize(9*d);
        c.drawText(apps ? "앱 검색" : "나만의 넓은 화면",sx+14*d,sy+48*d,paint);
        int cols = apps ? plan.appsColumns : plan.homeColumns, rows=apps ? plan.appsRows : plan.homeRows;
        float inner = 9*d+plan.margin*d*.34f;
        float cw=(sw-inner*2)/cols, ch=(sh-99*d)/rows;
        float icon=Math.min(cw*.66f,ch*.60f)*plan.iconPercent/100f;
        for(int r=0;r<rows;r++) for(int col=0;col<cols;col++) {
            int i=r*cols+col; float x=sx+inner+cw*(col+.5f), y=sy+66*d+ch*(r+.5f);
            rounded(c,x-icon/2,y-icon/2,icon,icon,icon*.26f,colors[i%colors.length]);
            paint.setColor(0xAAFFFFFF); paint.setStrokeWidth(Math.max(1,icon*.08f));
            c.drawLine(x-icon*.17f,y,x+icon*.17f,y,paint);
            if(i%2==0) c.drawLine(x,y-icon*.17f,x,y+icon*.17f,paint);
            if(plan.labels) { paint.setTextSize(Math.min(7*d,cw*.21f)); paint.setTextAlign(Paint.Align.CENTER);
                paint.setColor(0xFFB4C7C5); c.drawText("앱 "+(i+1),x,y+icon/2+9*d,paint); paint.setTextAlign(Paint.Align.LEFT); }
        }
        rounded(c,sx+sw/2-23*d,sy+sh-12*d,46*d,3*d,2*d,0xFFB4C7C5);
    }
}
