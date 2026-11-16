import { getChatGPTUser } from './chatgpt-auth';
import { koreaDate } from './lib/benefits';
import BenefitBoard from './components/benefit-board';
export const dynamic = 'force-dynamic';
export default async function Home() {
  const user = await getChatGPTUser();
  return <BenefitBoard signedIn={!!user} initialDate={koreaDate()} />;
}
