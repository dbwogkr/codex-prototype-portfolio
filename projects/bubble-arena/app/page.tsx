import {getChatGPTUser} from './chatgpt-auth';
import Game from './game-client';
export const dynamic='force-dynamic';
export default async function Page(){const user=await getChatGPTUser();return <Game user={user?{id:user.userId}:null}/>;}
