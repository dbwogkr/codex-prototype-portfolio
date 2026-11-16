import { env } from 'cloudflare:workers';
import { getChatGPTUser } from '../../chatgpt-auth';
import { handleApi } from '../../../lib/api-service.mjs';

export const dynamic='force-dynamic';
async function dispatch(request:Request){
  const user=await getChatGPTUser();
  return handleApi(request,{db:env.DB,userId:user?.userId??null});
}
export const GET=dispatch;
export const POST=dispatch;
export const DELETE=dispatch;
