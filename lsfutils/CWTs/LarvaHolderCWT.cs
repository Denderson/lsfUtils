using Watcher;
using System.Runtime.CompilerServices;

namespace lsfUtils.CWTs
{
    public static class LarvaHolderCWT
    {

        public static readonly ConditionalWeakTable<BoxWorm.LarvaHolder, DataClass> larvaHolderCWT = new();
        public static bool TryGetData(BoxWorm.LarvaHolder key, out DataClass data)
        {
            if (key != null)
            {
                data = larvaHolderCWT.GetOrCreateValue(key);
            }
            else data = null;

            return data != null;
        }
        public class DataClass
        {
            public bool fireBoxWorm = false;
            public bool snowBoxWorm = false;
        }
    }
}